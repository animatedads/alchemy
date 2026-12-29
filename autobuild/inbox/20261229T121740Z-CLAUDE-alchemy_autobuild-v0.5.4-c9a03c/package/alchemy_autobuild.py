#!/usr/bin/env python3
"""Alchemy Autobuild v0.5.4: a queue that moves, and tests that leave nothing running.

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.

Extends v0.5.2 without modifying it. (Not v0.5.3: that one adds the Python
gate, which is the Architect's to switch on. The two can be joined later.)

1. ORDER. v0.5.1 read the list of waiting submissions once and worked through
   all of it before it looked again; a ZIP in Downloads waited as long. Now
   the list is read again before every submission, Downloads are looked at in
   between, and every sphere goes ahead of the packages (Tom's rule: a sphere's
   tests do not need its package). Of the spheres on main a few do look at their
   package's files. So a sphere that fails while something older still waits is
   put back without a result, and has its ordinary turn later; only that one
   counts. Nothing is guessed from its files. The rest stays oldest first.

2. READING THE LIST. A branch autobuild-submit/ID that has a receipt is passed
   over by its name, and what a commit holds is remembered. Before, every branch
   that was ever submitted cost two git processes on every look.

3. WHAT A TEST LEAVES BEHIND. Every test gets a mark in its environment. When
   it has ended, or ran out of time, every process that carries the mark is
   ended, also one that made itself a session leader. The result says which
   (tests[].left_running); the verdict of the test is not changed by it.
   Output goes through files, not pipes: a process left behind that held the
   pipe could keep the runner waiting for ever, also after a timeout.

Config (config.json), both optional, both true if left out:
    spheres_first       false: strictly oldest first
    end_leftovers       false: leave them running, and only report them
"""
from __future__ import annotations

import importlib.util
import json
import os
import signal
import subprocess
import sys
import tempfile
import time
import uuid
from pathlib import Path, PurePosixPath

HERE = Path(__file__).resolve().parent
VERSION = "0.5.4"
MARK = "ALCHEMY_AUTOBUILD_TEST_MARK"


def _packages_dir():
    """Where the earlier versions are: told, or beside this one, or in the service's own checkout."""
    told = os.environ.get("ALCHEMY_REPO_ROOT")
    root = os.environ.get("ALCHEMY_AUTOBUILD_ROOT") or Path.home() / "alchemy-autobuild"
    for d in ([Path(told) / "packages"] if told else []) + [HERE.parent, Path(root) / "repo/packages"]:
        if (d / "alchemy_autobuild_v0.5.2/alchemy_autobuild.py").is_file():
            return d
    return HERE.parent


V052_PATH = _packages_dir() / "alchemy_autobuild_v0.5.2" / "alchemy_autobuild.py"


def _load_v052():
    if not V052_PATH.is_file():
        raise RuntimeError("alchemy_autobuild_v0.5.2 dependency not found: " + str(V052_PATH))
    spec = importlib.util.spec_from_file_location("alchemy_autobuild_v052_base", V052_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


_v052 = _load_v052()
_v051 = _v052._v051
_v05 = _v051._v05
_v4 = _v051._base._v4
_v3 = _v051._v3
_inbox = sys.modules[_v05.BranchSubmission.__module__]
_git = _inbox._git

# --------------------------------------------------------------- 3. leftovers

_END_LEFTOVERS = True


def marked(mark):
    """The processes that carry this mark: {pid: what they are}."""
    want = (MARK + "=" + mark).encode()
    found = {}
    for p in Path("/proc").iterdir():
        if not p.name.isdigit() or int(p.name) == os.getpid():
            continue
        try:
            if want not in (p / "environ").read_bytes().split(b"\0"):
                continue
            # the program and its script only: a command line may hold a password, and results are published
            argv = (p / "cmdline").read_bytes().split(b"\0")[:2]
        except OSError:
            continue
        found[int(p.name)] = " ".join(Path(a.decode(errors="replace")).name for a in argv if a)
    return found


def end_leftovers(mark, wait=2.0):
    """End them: asked first, then made to. Returns what was found."""
    seen = {}
    for sig, patience in ((signal.SIGTERM, wait), (signal.SIGKILL, wait)):
        until = time.monotonic() + patience
        asked = set()
        while True:
            now = marked(mark)
            seen.update(now)
            if not now:
                return sorted(seen.values())
            if not _END_LEFTOVERS:
                return sorted(seen.values())
            for pid in now:
                if pid not in asked:
                    asked.add(pid)
                    try:
                        os.kill(pid, sig)
                    except OSError:
                        pass
            if time.monotonic() > until:
                break
            time.sleep(0.05)
    return sorted(seen.values())


def run(argv, cwd=None, env=None, timeout=None):
    """v0.3 run(), with the same answer, plus left_running where something was."""
    env = dict(os.environ if env is None else env)
    mark = uuid.uuid4().hex
    env[MARK] = mark
    with tempfile.TemporaryFile() as out, tempfile.TemporaryFile() as err:
        a = time.time_ns()
        child = subprocess.Popen(argv, cwd=cwd, env=env, stdout=out, stderr=err)
        timed_out = False
        try:
            child.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            timed_out = True
            child.kill()
            child.wait()
        except BaseException:                      # the service is being stopped
            child.kill()
            child.wait()
            end_leftovers(mark)
            raise
        b = time.time_ns()
        left = end_leftovers(mark)
        texts = []
        for f in (out, err):
            f.seek(0)
            texts.append(f.read().decode("utf-8", errors="replace"))
    r = dict(
        argv=argv,
        returncode=None if timed_out else child.returncode,
        timed_out=timed_out,
        stdout=texts[0],
        stderr=texts[1],
        started_at=_v3.iso(a),
        ended_at=_v3.iso(b),
        elapsed_ms=round((b - a) / 1e6, 3),
    )
    if left:
        r["left_running"] = left
    return r


_v4._base_run = run                                # v0.4's per-test environment stays around it

# --------------------------------------------------------- 2. reading the list

_held = {}                                         # commit -> the ready.json paths it adds


def _ready_paths(repo, base_ref, commit, inbox):
    if commit not in _held:
        try:
            merge_base = _git(repo, "merge-base", base_ref, commit).strip()
        except _inbox.BranchInboxError:
            return []                              # no common history; asked again next time
        changed = _git(repo, "diff", "--name-only", "--diff-filter=A", merge_base, commit, "--", inbox)
        prefix = PurePosixPath(inbox).parts
        paths = []
        for text in changed.splitlines():
            parts = PurePosixPath(text).parts
            if len(parts) == len(prefix) + 2 and parts[:len(prefix)] == prefix and parts[-1] == "ready.json":
                paths.append(text)
        _held[commit] = paths
    return _held[commit]


def pending_submissions(repo, *, remote="origin", base="main", inbox="autobuild/inbox", receipts="autobuild/receipts"):
    """The same answer as v0.5's branch_inbox.pending_submissions, with less work."""
    repo = Path(repo)
    _inbox.fetch_remote_heads(repo, remote)
    base_ref = f"refs/remotes/{remote}/{base}"
    done = {p.name[:-5] for p in (repo / receipts).glob("*.json")}
    found = {}
    for line in _git(repo, "for-each-ref", "--format=%(refname)%09%(objectname)", f"refs/remotes/{remote}/").splitlines():
        if not line.strip():
            continue
        ref, commit = line.split("\t", 1)
        if ref in (base_ref, f"refs/remotes/{remote}/HEAD"):
            continue
        branch = ref.removeprefix(f"refs/remotes/{remote}/")
        if branch.startswith("autobuild-submit/") and branch.removeprefix("autobuild-submit/") in done:
            continue
        for path in _ready_paths(repo, base_ref, commit, inbox):
            sid = PurePosixPath(path).parts[-2]
            if sid in done:
                continue
            sub = _inbox.BranchSubmission(sid, branch, ref, commit, path)
            prior = found.get(sid)
            if prior and (prior.commit != sub.commit or prior.ready_path != sub.ready_path):
                raise _inbox.BranchInboxError(f"submission id appears on multiple branch tips: {sid}")
            found[sid] = sub
    return [found[k] for k in sorted(found)]


_v05.pending_submissions = pending_submissions

# ------------------------------------------------------------------- 1. order

_sphere = {}                                       # (commit, id) -> is it a sphere?
_AHEAD = False                                     # a sphere is being tried before its turn


class NotYet(BaseException):
    """A sphere failed before its turn. Not an Exception: v0.5 writes an ERROR receipt for those."""


def is_sphere(repo, sub):
    """A sphere is what is published under spheres/, whatever kind it calls itself."""
    if not isinstance(sub, _inbox.BranchSubmission):
        return False
    key = (sub.commit, sub.name)
    if key not in _sphere:
        try:
            ready = _inbox.read_ready(Path(repo), sub)
            root = (PurePosixPath(sub.ready_path).parent / ready.get("package_path", "package")).as_posix()
            m = json.loads(_git(Path(repo), "show", f"{sub.commit}:{root}/integration.json"))
            _sphere[key] = PurePosixPath(m["publish"]["tree"]["path"]).parts[0] == "spheres"
        except Exception:
            _sphere[key] = False                   # its own turn will say what is wrong with it
    return _sphere[key]


def choose(c, waiting, not_yet=()):
    """The next of the waiting submissions, which come oldest first."""
    if c.get("spheres_first", True):
        for sub in waiting:
            if sub.name not in not_yet and is_sphere(c["repo"], sub):
                return sub
    return waiting[0]


_v04_run = _v3.run


def _run_one_test(argv, cwd=None, env=None, timeout=None):
    r = _v04_run(argv, cwd, env, timeout)
    if _AHEAD and (r["returncode"] != 0 or r["timed_out"]):
        raise NotYet(argv)                         # v0.3 has written nothing into the repository yet
    return r


_v3.run = _run_one_test


class Runner(_v052.Runner):
    """v0.5.2 Runner; the queue is looked at again before every submission."""

    def __init__(self, c, start_ns=None):
        global _END_LEFTOVERS
        super().__init__(c, start_ns)
        self.not_yet = set()
        _END_LEFTOVERS = bool(c.get("end_leftovers", True))
        _v3.state(c, self.start_ns, "started", intake="all-post-start-zips-oldest-first/" + VERSION,
                  spheres_first=bool(c.get("spheres_first", True)), end_leftovers=_END_LEFTOVERS)

    def poll_git(self, force=False):
        global _AHEAD
        if not self.c.get("git_intake", True):
            return []
        now = time.monotonic()
        if not force and now < self.next_git_poll:
            return []
        out = []
        tried = set()                              # never twice in one round, whatever happened to its receipt
        not_yet = self.not_yet                     # spheres that wait for their turn after all
        try:
            while True:
                _v3.sync_repo(self.c)
                waiting = [s for s in _v3.git_pending_submissions(self.c) if s.name not in tried]
                if not waiting:
                    break
                sub = choose(self.c, waiting, not_yet)
                ahead = sub is not waiting[0]
                _v3.state(self.c, self.start_ns, "git-running", submission_id=sub.name,
                          since=_v3.iso(time.time_ns()), waiting_behind_it=len(waiting) - 1,
                          before_its_turn=ahead)
                _AHEAD = ahead
                try:
                    r = _v3.integrate_git_submission(self.c, sub, self.start_ns)
                except NotYet:
                    not_yet.add(sub.name)
                    _v3.state(self.c, self.start_ns, "git-not-yet", submission_id=sub.name,
                              reason="failed before its turn; it will run again in its turn")
                    continue
                finally:
                    _AHEAD = False
                tried.add(sub.name)
                _v3.state(self.c, self.start_ns, "git-" + r["status"].lower(),
                          submission_id=sub.name, run_id=r["run_id"], outcome=r["status"])
                out.append((sub.name, r["status"]))
                self.poll_downloads()              # a ZIP does not wait for the whole queue
        except Exception as e:
            _v3.state(self.c, self.start_ns, "git-sync-error", error=str(e))
            out.append(("git-sync", "ERROR: " + str(e)))
        self.next_git_poll = time.monotonic() + self.c["git_poll"]
        return out


_base_load_config = _v051.load_config


def load_config(path=None):
    c = _base_load_config(path)
    raw = json.loads(Path(path).read_text()) if path else {}
    for k in ("spheres_first", "end_leftovers"):
        v = raw.get(k, True)
        if not isinstance(v, bool):
            raise ValueError(f"{k} must be true or false")
        c[k] = v
    return c


# v0.5.1 loop() and main() build Runner and config through their module globals.
_v051.Runner = Runner
_v052.Runner = Runner
_v051.load_config = load_config
_v052.load_config = load_config

loop = _v051.loop
status = _v051.status
list_pending = _v051.list_pending
process_zip = _v051.process_zip
classify = _v051.classify
candidates = _v051.candidates
zip_mode = _v052.zip_mode


def main(argv=None):
    return _v051.main(argv)


if __name__ == "__main__":
    sys.exit(main())
