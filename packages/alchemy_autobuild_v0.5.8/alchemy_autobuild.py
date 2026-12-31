#!/usr/bin/env python3
"""Alchemy Autobuild v0.5.8: a checkout that a crash of the machine has damaged mends itself.

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31, on top of v0.5.7 (Claude, Opus 5.6), which is loaded and not changed.

On 31 Dec 2026 the build host went down at 05:42:14 UTC and was back at 05:45:57. Git had just made a file for a new
branch, refs/remotes/origin/autobuild-submit/<id>; after the restart the file was there and empty. From then on every
"git fetch" ended with 1 ("bad object refs/remotes/..."), and nothing was built until the file was removed by hand, 54
minutes later. v0.5.7 would have had git's words in the log, and would not have mended it: it takes a fetch that fails
for the network.

  1. WHAT A CRASH LEAVES IS MENDED, when the runner starts and whenever main cannot be brought up to date:
       a ref file that is empty or is not a ref     removed; a branch is put back from its own log; fetch writes the rest
       a ref to an object that is not there         the same
       HEAD that is empty or is not a HEAD          points at the branch again
       config that is empty or has lost its origin  written again from config.json
       an index that git cannot read                read again from HEAD
       object files with nothing in them            taken out; git fetches what it needs
     What was there, when there was anything, is kept in <root>/strays/<time>/. queue.log says checkout-put-right.
  2. THE LAST RESORT. When the same trouble in the checkout has lasted 30 minutes ("reclone_after_minutes"; 0: never),
     GitHub answers, no slot is building and the disk has room, the checkout is put aside as <root>/repo.broken-<time>
     and cloned again. Once in 24 hours. queue.log says checkout-made-new.
  3. WHAT THE QUEUE DOES IS PRINTED, one line for each event, as it goes to queue.log: on the console when the runner
     is started by hand, in the journal when systemd starts it. Each line of queue.log is on the disk before the next
     thing is done.
  4. WHAT WAS CUT OFF IS NAMED. A build that was in a slot when the runner died has no receipt and runs again; at the
     start queue.log says found-interrupted, with the submissions.
"""
from __future__ import annotations

import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
VERSION = "0.5.8"
REF_TEXT = re.compile(r"\A(?:[0-9a-f]{40}|[0-9a-f]{64}|ref: refs/\S+)\n?\Z")
HEAD_TEXT = re.compile(r"\A(?:[0-9a-f]{40}|[0-9a-f]{64}|ref: refs/heads/\S+)\n?\Z")
BAD_REF = re.compile(r"(?:bad object|ignoring broken ref|ignoring dangling symref|broken ref|is not a valid ref name:?) (refs/\S+)")
BAD_INDEX = re.compile(r"index file (?:corrupt|smaller than expected|open failed)|bad (?:index file|signature)|"
                       r"index uses \S+ extension|unknown index entry format|bad index version", re.I)
RECLONE_REST_SECONDS = 24 * 3600


def _packages_dir():
    """Where the earlier versions are: told, or beside this one, or in the service's own checkout."""
    told = os.environ.get("ALCHEMY_REPO_ROOT")
    root = os.environ.get("ALCHEMY_AUTOBUILD_ROOT") or Path.home() / "alchemy-autobuild"
    for d in ([Path(told) / "packages"] if told else []) + [HERE.parent, Path(root) / "repo/packages"]:
        if (d / "alchemy_autobuild_v0.5.7/alchemy_autobuild.py").is_file():
            return d
    return HERE.parent


V057_PATH = _packages_dir() / "alchemy_autobuild_v0.5.7" / "alchemy_autobuild.py"


def _load_v057():
    if not V057_PATH.is_file():
        raise RuntimeError("alchemy_autobuild_v0.5.7 dependency not found: " + str(V057_PATH))
    spec = importlib.util.spec_from_file_location("alchemy_autobuild_v057_base", V057_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


_v057 = _load_v057()
_v056 = _v057._v056
_v3, _v051, _v052, _v054, _inbox = _v057._v3, _v057._v051, _v057._v052, _v057._v054, _v057._inbox
GitError, OtherRunner = _v057.GitError, _v057.OtherRunner
LOCK = "runner.lock"                               # v0.5.7's. It reads a runner's script for this name: one without it is
assert LOCK == _v057.LOCK                          # taken for a version that knows no lock, and nothing would be built
_v056.VERSION = VERSION
_v056.__file__ = str(Path(__file__).resolve())     # so a slot's process is this version too

# ------------------------------------------------------ 3. what the queue does is printed


def _write(root, event, **kw):
    """v0.5.6 _log(): the line is on the disk before the next thing is done, and it is printed."""
    rec = dict(at=_v3.iso(time.time_ns()), event=event)
    rec.update(kw)
    p = Path(root) / "queue.log"
    p.parent.mkdir(parents=True, exist_ok=True)
    with p.open("a", encoding="utf-8") as f:
        f.write(json.dumps(rec, sort_keys=True) + "\n")
        f.flush()
        os.fsync(f.fileno())
    try:
        said = " ".join(f"{k}={json.dumps(v) if not isinstance(v, str) else v}" for k, v in sorted(kw.items()) if v not in (None, "", []))
        print(f"{rec['at'][11:19]} {event} {said}"[:400], flush=True)
    except (OSError, ValueError):
        pass                                       # a console that has gone away does not stop the queue


_v057._base_log = _write                           # v0.5.7 _log() decides what is said again; this writes it
_log = _v057._log

# ------------------------------------------------------ 1. what a crash leaves is mended


def _g(repo, *args):
    """(exit status, what git printed, what git said)."""
    cp = subprocess.run(["git", "-C", str(repo), *args], text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return cp.returncode, cp.stdout.strip(), cp.stderr.strip()


def _keep(c, stamp, rel, data, kept):
    """Put aside what was in a damaged file, when there was anything in it."""
    if not data:
        return
    top = Path(c["root"]) / "strays" / stamp
    dst = top / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(data)
    if str(top) not in kept:
        kept.append(str(top))


def _from_its_log(repo, dot, name):
    """The last commit that the ref's own log has, when that commit is there."""
    try:
        lines = (dot / "logs" / name).read_text(errors="replace").splitlines()
    except OSError:
        return None
    for line in reversed(lines[-20:]):
        parts = line.split("\t", 1)[0].split()
        if len(parts) >= 2 and re.fullmatch(r"[0-9a-f]{40,64}", parts[1]) and set(parts[1]) != {"0"} \
                and _g(repo, "cat-file", "-e", parts[1] + "^{commit}")[0] == 0:
            return parts[1]
    return None


def _mend_ref(c, repo, dot, name, stamp, found, kept, why):
    """Take a ref away that git cannot use, and put a branch back from its own log."""
    path = dot / name
    try:
        _keep(c, stamp, name, path.read_bytes().strip(), kept)
        path.unlink()
    except OSError:
        pass
    _g(repo, "update-ref", "--no-deref", "-d", name)                 # also when it is in packed-refs
    back = ""
    if name.startswith("refs/heads/"):
        sha = _from_its_log(repo, dot, name)
        if sha is None and name == "refs/heads/" + c["branch"]:
            rc, sha, _ = _g(repo, "rev-parse", "-q", "--verify", f"refs/remotes/origin/{c['branch']}^{{commit}}")
            sha = sha if rc == 0 else None
        if sha and _g(repo, "update-ref", name, sha)[0] == 0:
            back = f", put back at {sha[:10]}"
    elif name.startswith("refs/remotes/"):
        back = ", and the next fetch writes it again"
    found.append(f"{name} {why}{back}")


def mend(c):
    """Mend what a crash of the machine leaves in the service's checkout. {found, kept}, or None when nothing was wrong."""
    repo, branch = Path(c["repo"]).resolve(), c["branch"]
    dot = repo / ".git"
    if not dot.is_dir():
        return None
    stamp = time.strftime("%Y%m%dT%H%M%SZ", time.gmtime())
    found, kept = [], []

    # HEAD and config first: without them git does not know that this is a repository
    try:
        head = (dot / "HEAD").read_bytes()
    except OSError:
        head = b""
    if not HEAD_TEXT.match(head.decode("ascii", "replace")):
        _keep(c, stamp, "HEAD", head.strip(), kept)
        (dot / "HEAD").write_text(f"ref: refs/heads/{branch}\n")
        found.append("HEAD was empty" if not head.strip() else "HEAD was not a HEAD")
    rc, url, _ = _g(repo, "config", "--get", "remote.origin.url")
    if rc or not url:
        try:
            old = (dot / "config").read_bytes()
        except OSError:
            old = b""
        _keep(c, stamp, "config", old.strip(), kept)
        (dot / "config").write_text(
            "[core]\n\trepositoryformatversion = 0\n\tfilemode = true\n\tbare = false\n\tlogallrefupdates = true\n"
            f'[remote "origin"]\n\turl = {c["repo_url"]}\n\tfetch = +refs/heads/*:refs/remotes/origin/*\n'
            f'[branch "{branch}"]\n\tremote = origin\n\tmerge = refs/heads/{branch}\n'
            f'[user]\n\tname = {c["git_name"]}\n\temail = {c["git_email"]}\n')
        found.append("config was empty" if not old.strip() else "config had lost its origin")

    # object files with nothing in them: git takes them for objects that it has
    empty = []
    for d in (dot / "objects").glob("[0-9a-f][0-9a-f]"):
        try:
            empty += [e.path for e in os.scandir(d) if e.is_file(follow_symlinks=False) and e.stat().st_size == 0]
        except OSError:
            pass
    for path in empty:
        try:
            os.unlink(path)
        except OSError:
            pass
    if empty:
        found.append(f"{len(empty)} object file(s) with nothing in them")

    # refs: first the files, then whatever git itself still cannot use
    for path in sorted((dot / "refs").rglob("*")):
        if path.is_file() and not path.name.endswith(".lock"):
            try:
                text = path.read_bytes()
            except OSError:
                continue
            if not REF_TEXT.match(text.decode("ascii", "replace")):
                _mend_ref(c, repo, dot, path.relative_to(dot).as_posix(), stamp, found, kept,
                          "was empty" if not text.strip() else "was not a ref")
    for _ in range(200):
        rc, _out, said = _g(repo, "rev-list", "--no-walk", "--all")
        m = BAD_REF.search(said)
        if rc == 0 or not m:
            break
        _mend_ref(c, repo, dot, m.group(1).rstrip(".:,"), stamp, found, kept, "pointed at an object that is not there")

    # the index
    rc, _out, said = _g(repo, "diff-index", "--quiet", "--cached", "HEAD")
    if rc not in (0, 1) and BAD_INDEX.search(said):
        try:
            _keep(c, stamp, "index", (dot / "index").read_bytes(), kept)
            (dot / "index").unlink()
        except OSError:
            pass
        _g(repo, "read-tree", "HEAD")
        found.append("the index could not be read: " + said.splitlines()[-1][:120])
    return dict(found=found, kept=kept) if found else None


_base_put_right = _v057.put_right


def put_right(c, strays=False):
    """v0.5.7 put_right(), after what a crash leaves has been mended."""
    mine = mend(c)
    theirs = _base_put_right(c, strays)
    if not mine:
        return theirs
    return dict(found=mine["found"] + (theirs or {}).get("found", []), kept=mine["kept"] + (theirs or {}).get("kept", []))


_v057.put_right = put_right

# --------------------------------------------------------------- 2. the last resort

_RUNNER = None                                     # the runner of this process
_trouble = {}                                      # root -> when the trouble in its checkout began
_refused = {}                                      # root -> why it was not made new, as last said


def _github_answers(c):
    cp = subprocess.run(["git", "ls-remote", "--heads", str(c["repo_url"]), "refs/heads/" + c["branch"]],
                        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return cp.returncode == 0 and bool(cp.stdout.strip())


def make_new(c, because):
    """Put the checkout aside and let it be cloned again. True when that was done."""
    root, repo = Path(c["root"]), Path(c["repo"])
    key = str(root)
    after = float(c.get("reclone_after_minutes", 30)) * 60
    began = _trouble.setdefault(key, time.monotonic())
    if after <= 0 or time.monotonic() - began < after or not (repo / ".git").is_dir():
        return False
    why_not = None
    if _RUNNER is not None and _RUNNER.running:
        why_not = "slots are building"
    elif not _github_answers(c):
        _trouble[key] = time.monotonic()           # the network, or GitHub: a new clone would not come either,
        return False                               # and the time without GitHub is not counted
    else:
        recent = [p for p in root.glob("repo.broken-*") if time.time() - p.stat().st_mtime < RECLONE_REST_SECONDS]
        packs = sum(p.stat().st_size for p in (repo / ".git/objects/pack").glob("*.pack")) if (repo / ".git/objects/pack").is_dir() else 0
        tree = getattr(_RUNNER, "tree_bytes", None) or 0
        need = int((packs + tree) * 1.2) + (1 << 30)
        free = shutil.disk_usage(root).free
        if recent:
            why_not = "it was made new less than 24 hours ago: " + recent[-1].name
        elif free < need:
            why_not = f"the disk has {free >> 20} MB free and a new clone needs about {need >> 20} MB"
    if why_not:
        if _refused.get(key) != why_not:
            _refused[key] = why_not
            _log(root, "checkout-not-made-new", why=why_not, because=because[:300])
        return False
    aside = root / ("repo.broken-" + time.strftime("%Y%m%dT%H%M%SZ", time.gmtime()))
    os.rename(repo, aside)
    _trouble.pop(key, None)
    _refused.pop(key, None)
    _log(root, "checkout-made-new", because=because[:300], kept=str(aside),
         trouble_for_minutes=round((time.monotonic() - began) / 60, 1))
    return True


_base_sync = _v3.sync_repo                         # v0.5.7's


def sync_repo(c):
    """v0.5.7 sync_repo(). Trouble in the checkout that lasts and cannot be mended ends with a new clone."""
    if _RUNNER is None or Path(c["root"]) != Path(_RUNNER.c["root"]):
        return _base_sync(c)
    try:
        r = _base_sync(c)
    except OtherRunner:
        raise
    except subprocess.CalledProcessError as e:
        if not make_new(c, str(e)):
            raise
        r = _base_sync(c)
    _trouble.pop(str(Path(c["root"])), None)
    return r


_v3.sync_repo = sync_repo

# ------------------------------------------------------------------ the runner


def interrupted(root):
    """Submissions that were in a slot when the runner before this one died: they have a job and no outcome."""
    out = []
    for job in sorted(Path(root).glob("slots/*/job.json")):
        outcome = job.with_name("outcome.json")
        try:
            if not outcome.is_file() or outcome.stat().st_mtime < job.stat().st_mtime:
                out.append(json.loads(job.read_text())["sub"]["name"])
        except (OSError, ValueError, KeyError):
            continue
    return out


class Runner(_v057.Runner):
    """v0.5.7 Runner; it looks at its checkout before it starts."""

    def __init__(self, c, start_ns=None):
        global _RUNNER
        cut_off = interrupted(c["root"])
        super().__init__(c, start_ns)
        _RUNNER = self
        if _v057._blocked is not None:
            return                                 # another runner works here: its checkout, its slots
        if cut_off:
            _log(c["root"], "found-interrupted", submission_ids=cut_off,
                 next="they were in a slot when the runner before this one died; they have no receipt and run again")
        try:
            done = mend(c)
        except Exception as e:                     # the start must not fail for it; the first sync says what is wrong
            done = None
            _log(c["root"], "error", error="looking at the checkout: " + str(e))
        if done:
            _log(c["root"], "checkout-put-right", because="found at the start", **done)


_base_load_config = _v056.load_config


def load_config(path=None):
    c = _base_load_config(path)
    raw = json.loads(Path(path).read_text()) if path else {}
    n = raw.get("reclone_after_minutes", 30)
    if isinstance(n, bool) or not isinstance(n, (int, float)) or n < 0:
        raise ValueError("reclone_after_minutes must be a number, 0 or more (0: never)")
    c["reclone_after_minutes"] = n
    return c


for _m in (_v051, _v052, _v054, _v056, _v057):
    _m.Runner = Runner
    _m.load_config = load_config

for _name in dir(_v057):                           # everything else is v0.5.7's
    if not _name.startswith("__"):
        globals().setdefault(_name, getattr(_v057, _name))


def main(argv=None):
    return _v057.main(argv)


if __name__ == "__main__":
    sys.exit(main())
