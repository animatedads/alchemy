#!/usr/bin/env python3
"""Alchemy Autobuild v0.5.7: one runner for one root, and a checkout that puts itself right.

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-30, on top of v0.5.6 (Claude, Fable 5.2), which is loaded and not changed.

From 29 Dec 2026 22:19 to 30 Dec 18:41 UTC nothing was built. An older runner was still at work beside v0.5.6, in the
same checkout. It left two commits there that never reached GitHub; after that "merge --ff-only" could not work, and
was tried again some 8,000 times. The log did not have what git said.

  1. ONE RUNNER. <root>/runner.lock is held as long as the runner lives. A runner that finds it held, or that finds an
     older version at work on the same root (those know no lock), builds nothing, says who is there, and looks again.
  2. THE CHECKOUT PUTS ITSELF RIGHT. When main cannot be brought up to date, and the reason lies in the checkout, what
     is in the way is kept under a tag stray-<time> (files: <root>/strays/<time>) and main is what GitHub has.
  3. GIT'S OWN WORDS are in every git error. The same error again is written to queue.log once in ten minutes.
"""
from __future__ import annotations

import fcntl
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
VERSION = "0.5.7"
LOCK = "runner.lock"
STALE_LOCK_SECONDS = 600
SAY_AGAIN_SECONDS = 600


def _packages_dir():
    """Where the earlier versions are: told, or beside this one, or in the service's own checkout."""
    told = os.environ.get("ALCHEMY_REPO_ROOT")
    root = os.environ.get("ALCHEMY_AUTOBUILD_ROOT") or Path.home() / "alchemy-autobuild"
    for d in ([Path(told) / "packages"] if told else []) + [HERE.parent, Path(root) / "repo/packages"]:
        if (d / "alchemy_autobuild_v0.5.6/alchemy_autobuild.py").is_file():
            return d
    return HERE.parent


V056_PATH = _packages_dir() / "alchemy_autobuild_v0.5.6" / "alchemy_autobuild.py"


def _load_v056():
    if not V056_PATH.is_file():
        raise RuntimeError("alchemy_autobuild_v0.5.6 dependency not found: " + str(V056_PATH))
    spec = importlib.util.spec_from_file_location("alchemy_autobuild_v056_base", V056_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


_v056 = _load_v056()
_v3, _v051, _v052, _v054, _inbox = _v056._v3, _v056._v051, _v056._v052, _v056._v054, _v056._inbox
_v056.VERSION = VERSION
_v056.__file__ = str(Path(__file__).resolve())     # so a slot's process is this version too

# ------------------------------------------------------------ 3. git's own words


class GitError(subprocess.CalledProcessError):
    def __str__(self):
        lines = [x for x in (self.stderr or "").splitlines() if not x.startswith("hint:")]
        said = " ".join(" ".join(lines).split())[-600:]
        cmd = " ".join(str(x) for x in self.cmd)
        return f"{cmd}: exit {self.returncode}: {said or 'git said nothing'}"


def _with_words(e):
    return e if isinstance(e, GitError) else GitError(e.returncode, e.cmd, e.output, e.stderr)


def _git_said(c, *args, capture=False):
    """v0.3 git(), whose error has what git wrote."""
    cp = subprocess.run(["git", "-C", str(c["repo"]), *args], text=True, stderr=subprocess.PIPE,
                        stdout=subprocess.PIPE if capture else None)
    if cp.stderr:
        sys.stderr.write(cp.stderr)
        sys.stderr.flush()
    if cp.returncode:
        raise GitError(cp.returncode, cp.args, cp.stdout, cp.stderr)
    return cp.stdout if capture else ""


_v056._base_git = _git_said                        # v0.5.6 git() calls it: one push at a time, tried again

_base_log = _v056._log
_last_error = {}                                   # root -> [text, when written, how often since]


def _log(root, event, **kw):
    """v0.5.6 _log(); an error that says the same again is counted, and written once in ten minutes."""
    if event == "error":
        now, last = time.monotonic(), _last_error.get(str(root))
        if last and last[0] == kw.get("error") and now - last[1] < SAY_AGAIN_SECONDS:
            last[2] += 1
            return
        if last and last[0] == kw.get("error") and last[2]:
            kw["same_error_since"] = last[2]
        _last_error[str(root)] = [kw.get("error"), now, 0]
    elif event in ("start", "finish"):
        _last_error.pop(str(root), None)
    _base_log(root, event, **kw)


_v056._log = _log

# --------------------------------------------------------------- 1. one runner


class OtherRunner(RuntimeError):
    pass


_held = {}                                         # root -> the open lock file; closing it would give the lock away


def take_lock(root):
    """None when this process has the root's lock, else what the holder wrote into it."""
    key = str(Path(root).resolve())
    if key in _held:
        return None
    Path(root).mkdir(parents=True, exist_ok=True)
    f = open(Path(root) / LOCK, "a+")
    try:
        fcntl.lockf(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        f.seek(0)
        said = f.read().strip()
        f.close()
        return said or "a runner that did not write its name"
    f.seek(0)
    f.truncate()
    f.write(f"pid {os.getpid()}, v{VERSION}, since {_v3.iso(time.time_ns())}\n")
    f.flush()
    _held[key] = f
    return None


def _root_of(pid, argv):
    """The root that a runner's process works in, or None."""
    p = Path("/proc") / str(pid)
    env = dict(x.split(b"=", 1) for x in (p / "environ").read_bytes().split(b"\0") if b"=" in x)
    home = Path(os.fsdecode(env.get(b"HOME", b"/")))

    def full(x):
        x = str(x)
        if x == "~" or x.startswith("~/"):
            return home / x[2:]
        return Path(os.readlink(p / "cwd")) / x

    conf = None
    for i, a in enumerate(argv):
        if a == "--config" and i + 1 < len(argv):
            conf = argv[i + 1]
        elif a.startswith("--config="):
            conf = a.split("=", 1)[1]
    root = home / "alchemy-autobuild"
    if conf:
        root = json.loads(full(conf).read_text()).get("root") or root
    return full(root).resolve()


def older_runners(root):
    """Processes of versions before this one at work on this root: they do not know the lock."""
    want, out = Path(root).resolve(), []
    for p in Path("/proc").iterdir():
        if not p.name.isdigit() or int(p.name) == os.getpid():
            continue
        try:
            argv = [os.fsdecode(a) for a in (p / "cmdline").read_bytes().split(b"\0")]
            if not Path(argv[0]).name.startswith("python"):
                continue
            script = next((a for a in argv[1:] if a and not a.startswith("-")), "")
            if Path(script).name != "alchemy_autobuild.py" or {"--worker", "--status", "--print-config", "--list-pending"} & set(argv):
                continue
            script = Path(os.readlink(p / "cwd")) / script
            if LOCK in script.read_text(errors="replace") or _root_of(p.name, argv) != want:
                continue
        except (OSError, ValueError, AttributeError):
            continue                               # gone meanwhile, or not ours to read
        out.append(f"pid {p.name}, {script.parent.name}")
    return sorted(out)


_blocked = None                                    # who was in the way when this runner last looked


def only_runner(root):
    """Raises OtherRunner, with its name, unless this process is the only runner of the root."""
    global _blocked
    held = take_lock(root)
    others = [held] if held else older_runners(root)
    if others:
        _blocked = "; ".join(others)
        raise OtherRunner("another runner works on " + str(root) + ", so this one builds nothing: " + _blocked)
    _blocked = None


_RUNNER_OF = None                                  # the service's root, in the runner's own process only
_base_state = _v3.state


def state(c, *args, **kw):
    """v0.3 state(). runner-state.json is the working runner's: one that waits for it does not write there."""
    if _blocked is None or Path(c["root"]) != _RUNNER_OF:
        _base_state(c, *args, **kw)


_v3.state = state

# --------------------------------------------------- 2. the checkout puts itself right

_base_sync = _v3.sync_repo


def sync_repo(c):
    """v0.4.2 sync_repo(). In the runner: only when it is the only one, and a checkout that cannot follow is put right."""
    if _RUNNER_OF is None or Path(c["root"]) != _RUNNER_OF:
        return _base_sync(c)
    only_runner(c["root"])
    repo, branch = Path(c["repo"]), c["branch"]
    try:
        if (repo / ".git").is_dir() and (repo / ".git/HEAD").read_text().strip() != "ref: refs/heads/" + branch:
            _righted(c, "the checkout is not at " + branch)    # before v0.4.2 goes back to main and leaves behind what was there
        try:
            _base_sync(c)
        except subprocess.CalledProcessError as e:
            if not _righted(c, str(_with_words(e))):
                raise
            _base_sync(c)
        _send_what_waits(c)
    except subprocess.CalledProcessError as e:
        raise _with_words(e) from None


def _righted(c, because, strays=False):
    done = put_right(c, strays)
    if done:
        _log(c["root"], "checkout-put-right", because=because, **done)
    return bool(done)


def _send_what_waits(c):
    """A result that was committed when GitHub could not be reached. The slots push past it, and main would split.

    Only what the runner itself wrote is sent. Somebody else's commit on this main is kept under a tag, and not published.
    """
    remote = f"refs/remotes/origin/{c['branch']}"
    ahead = _git_said(c, "log", "--format=%s", f"{remote}..HEAD", capture=True).splitlines()
    if not ahead:
        return
    if all(x.startswith("autobuild: ") for x in ahead):
        _v3.git(c, "push", "origin", c["branch"])
        _log(c["root"], "sent-later", commits=ahead[:10])
    elif _righted(c, "a commit on main that the runner did not make", strays=True):
        _base_sync(c)


_v3.sync_repo = sync_repo


def _git_at_work(repo):
    """Is some git process busy in this checkout?"""
    for p in Path("/proc").iterdir():
        if not p.name.isdigit():
            continue
        try:
            argv = [os.fsdecode(a) for a in (p / "cmdline").read_bytes().split(b"\0")]
            if Path(argv[0]).name != "git":
                continue
            cwd = Path(os.readlink(p / "cwd"))
        except OSError:
            continue
        if str(repo) in argv or cwd == repo or repo in cwd.parents:
            return True
    return False


def put_right(c, strays=False):
    """What was in the way and where it is kept; None when the reason is not in the checkout (or may go away by itself).

    strays: commits that are only ahead of GitHub are in the way too."""
    repo, branch = Path(c["repo"]).resolve(), c["branch"]
    if not (repo / ".git").is_dir():
        return None
    dot, remote = repo / ".git", f"refs/remotes/origin/{branch}"
    stamp = time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())
    found, kept = [], []

    def g(*args, ok=False):
        cp = subprocess.run(["git", "-C", str(repo), *args], text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if cp.returncode and not ok:
            raise GitError(cp.returncode, cp.args, cp.stdout, cp.stderr)
        return cp.stdout.strip() if not cp.returncode else ""

    def keep(what, name):
        tag, n = f"stray-{stamp}{name}", 1
        while g("rev-parse", "-q", "--verify", "refs/tags/" + tag, ok=True):
            n += 1
            tag = f"stray-{stamp}{name}-{n}"
        g("tag", tag, what)
        kept.append("tag " + tag)

    for lock in (dot / "index.lock", dot / "HEAD.lock", dot / "refs/heads" / (branch + ".lock")):
        try:
            age = time.time() - lock.stat().st_mtime
        except OSError:
            continue
        if age < STALE_LOCK_SECONDS or _git_at_work(repo):
            return None                            # somebody is at work here: it goes away, or it gets old
        lock.unlink(missing_ok=True)
        found.append(f"{lock.name}, {int(age // 60)} minutes old, and no git at work")
    try:
        g("fetch", "origin", f"+refs/heads/{branch}:{remote}")
    except GitError:
        if not found:
            return None                            # the network, or GitHub: nothing is wrong here

    for name, op in (("rebase-merge", "rebase"), ("rebase-apply", "rebase"), ("MERGE_HEAD", "merge"),
                     ("CHERRY_PICK_HEAD", "cherry-pick"), ("REVERT_HEAD", "revert")):
        if (dot / name).exists():
            g(op, "--abort", ok=True)
            if (dot / name).exists():
                g(op, "--quit", ok=True)
            found.append(f"a {op} that was not finished")
    edits = g("status", "--porcelain", "--untracked-files=no").splitlines()
    if edits:
        saved = g("stash", "create", "autobuild: edits found in the runner's checkout", ok=True)
        if saved:
            keep(saved, "-edits")
        else:                                      # an index with conflicts cannot be stashed: the difference as text
            d = Path(c["root"]) / "strays" / stamp
            d.mkdir(parents=True, exist_ok=True)
            (d / "edits.diff").write_text(g("diff", "HEAD", ok=True) + "\n")
            kept.append(str(d / "edits.diff"))
        found.append(f"{len(edits)} edited file(s): " + ", ".join(x[2:].strip() for x in edits[:5]))
    at = g("symbolic-ref", "-q", "--short", "HEAD", ok=True)
    if at != branch:
        if not at and g("rev-list", "-n", "1", "HEAD", "--not", "--branches", "--remotes", "--tags", ok=True):
            keep("HEAD", "-head")
        found.append("the checkout was at " + (at or "a commit without a branch") + ", not at " + branch)

    split = False
    if g("rev-parse", "-q", "--verify", "refs/heads/" + branch, ok=True):
        ahead, behind = (int(x) for x in g("rev-list", "--left-right", "--count", f"refs/heads/{branch}...{remote}").split())
        if ahead and (behind or strays):           # ahead only: _send_what_waits() decides
            split = True
            keep("refs/heads/" + branch, "")
            said = g("log", "--format=%h %s", "-n", "5", f"{remote}..refs/heads/{branch}").splitlines()
            found.append(f"{ahead} commit(s) that never reached GitHub: " + "; ".join(said))
        if behind:
            coming = g("-c", "core.quotePath=false", "diff", "--name-only", "--no-renames", "--diff-filter=A",
                       "refs/heads/" + branch, remote).splitlines()
            tracked = set(g("-c", "core.quotePath=false", "ls-files").splitlines())
            blocks = [x for x in coming if x not in tracked and ((repo / x).is_file() or (repo / x).is_symlink())]
            if blocks:
                split, d = True, Path(c["root"]) / "strays" / stamp
                for x in blocks:
                    (d / x).parent.mkdir(parents=True, exist_ok=True)
                    shutil.move(str(repo / x), str(d / x))
                kept.append(str(d))
                found.append(f"{len(blocks)} file(s) in the way that git does not know: " + ", ".join(blocks[:5]))
    if not found:
        return None
    if split or not g("rev-parse", "-q", "--verify", "refs/heads/" + branch, ok=True):
        g("checkout", "-q", "-f", "-B", branch, remote)
        g("reset", "-q", "--hard", remote)
    else:
        g("checkout", "-q", "-f", branch)
    return dict(found=found, kept=kept)


# ------------------------------------------------------------------ the runner


class Runner(_v056.Runner):
    """v0.5.6 Runner, when it is the only one."""

    def __init__(self, c, start_ns=None):
        global _RUNNER_OF
        _RUNNER_OF = Path(c["root"])
        try:
            only_runner(c["root"])
        except OtherRunner:
            pass                                   # it starts, and waits; poll_git says for whom
        super().__init__(c, start_ns)

    def poll_downloads(self):
        try:
            only_runner(self.c["root"])
        except OtherRunner:
            return []                              # poll_git says it
        return super().poll_downloads()


_base_list_pending = _v051.list_pending


def list_pending(c):
    """v0.5.1 list_pending(). While a runner works on this root its checkout is not touched: what it fetched last is read."""
    if take_lock(c["root"]) is None and not older_runners(c["root"]):
        return _base_list_pending(c)
    keep_fetch, _inbox.fetch_remote_heads = _inbox.fetch_remote_heads, lambda *a, **k: None
    try:
        return [s.name for s in _v3.git_pending_submissions(c)]
    finally:
        _inbox.fetch_remote_heads = keep_fetch


for _m in (_v051, _v052, _v054, _v056):
    _m.Runner = Runner
_v051.list_pending = list_pending

for _name in dir(_v056):                           # everything else is v0.5.6's
    if not _name.startswith("__"):
        globals().setdefault(_name, getattr(_v056, _name))


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    r = _v056.main(argv)
    if "--once" in argv and _blocked:
        print("nothing was built: another runner is at work: " + _blocked, file=sys.stderr)
        return 75
    return r


if __name__ == "__main__":
    sys.exit(main())
