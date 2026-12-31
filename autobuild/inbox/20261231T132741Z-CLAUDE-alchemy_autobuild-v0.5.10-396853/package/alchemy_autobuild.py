#!/usr/bin/env python3
"""Alchemy Autobuild v0.5.10: a submission that was silently dropped is seen, and four small repairs.

Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31, on top of v0.5.8 (Claude, Fable 5.2), which is loaded and
not changed.

  E. NO SUBMISSION IS LOST TO A "RENAME". Git takes a new ready.json for a rename of an old one when the branch's tree no
     longer has the old one, and the runner asked only for added files: no receipt, no log line. It now asks with
     --no-renames. Submissions older than this fix that only now come into view are held back ("held_back").
  A. .git/config is written only when the value is not there already (it was written at every sync).
  B. A maintenance.lock that a stopped git left is removed. While it lies there git skips its own housekeeping and says
     nothing: the service's checkout had one from 27 Oct and 667 packs. With it gone git packs as it always does.
  C. runner.lock names the version that runs.
  D. --status says what runs, what waits and why, and the error when the last thing that happened was one.
"""
from __future__ import annotations

import datetime
import importlib.util
import json
import os
import subprocess
import sys
import time
from pathlib import Path, PurePosixPath

HERE = Path(__file__).resolve().parent
VERSION = "0.5.10"
# Submitted before the fix, never seen by the runner, so nobody has expected them for weeks. Publishing them by surprise
# cannot be undone. An empty "held_back" list in config.json lets them build.
HELD_BACK = ["20261023T181000Z-CHATGPT-wire-ui-runtime-sphere-v02-a91c7e",
             "20261023T181001Z-CHATGPT-wire-ui-renderer-conformance-v02-b84d2f",
             "20261212T114200Z-CHATGPT-remote-compute-mu-dev4-4536bc0d"]
STALE_MAINTENANCE_SECONDS = 3600


def _packages_dir():
    """Where the earlier versions are: told, or beside this one, or in the service's own checkout."""
    told = os.environ.get("ALCHEMY_REPO_ROOT")
    root = os.environ.get("ALCHEMY_AUTOBUILD_ROOT") or Path.home() / "alchemy-autobuild"
    for d in ([Path(told) / "packages"] if told else []) + [HERE.parent, Path(root) / "repo/packages"]:
        if (d / "alchemy_autobuild_v0.5.8/alchemy_autobuild.py").is_file():
            return d
    return HERE.parent


V058_PATH = _packages_dir() / "alchemy_autobuild_v0.5.8" / "alchemy_autobuild.py"


def _load_v058():
    if not V058_PATH.is_file():
        raise RuntimeError("alchemy_autobuild_v0.5.8 dependency not found: " + str(V058_PATH))
    spec = importlib.util.spec_from_file_location("alchemy_autobuild_v058_base", V058_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


_v058 = _load_v058()
_v057, _v056 = _v058._v057, _v058._v056
_v3, _v051, _v052, _v054, _inbox = _v058._v3, _v058._v051, _v058._v052, _v058._v054, _v058._inbox
LOCK = "runner.lock"                               # v0.5.7 reads a runner's script for this name
assert LOCK == _v057.LOCK
_v056.VERSION = VERSION
_v056.__file__ = str(Path(__file__).resolve())     # so a slot's process is this version too
_v057.VERSION = VERSION                            # C: what take_lock() writes into runner.lock
_log = _v058._log

# ------------------------------------------------- E. no submission is lost to a "rename"


def _ready_paths(repo, base_ref, commit, inbox):
    """v0.5.4 _ready_paths(), with --no-renames: a ready.json that the branch brings is an added one, whatever it looks like."""
    if commit not in _v054._held:
        try:
            merge_base = _v054._git(repo, "merge-base", base_ref, commit).strip()
        except _inbox.BranchInboxError:
            return []
        changed = _v054._git(repo, "diff", "--name-only", "--no-renames", "--diff-filter=A", merge_base, commit, "--", inbox)
        prefix = PurePosixPath(inbox).parts
        paths = []
        for text in changed.splitlines():
            parts = PurePosixPath(text).parts
            if len(parts) == len(prefix) + 2 and parts[:len(prefix)] == prefix and parts[-1] == "ready.json":
                paths.append(text)
        _v054._held[commit] = paths
    return _v054._held[commit]


_v054._ready_paths = _ready_paths

_base_pending = _v3.git_pending_submissions
_said_held_back = set()


def git_pending_submissions(c):
    """The waiting submissions, without those that "held_back" names."""
    keep = set(c.get("held_back", HELD_BACK))
    out = []
    for s in _base_pending(c):
        if s.name not in keep:
            out.append(s)
        elif s.name not in _said_held_back:
            _said_held_back.add(s.name)
            _log(c["root"], "held-back", submission_id=s.name,
                 why='named in "held_back"; take it out of that list in config.json to have it built')
    return out


_v3.git_pending_submissions = git_pending_submissions

# ------------------------------------------------- A. .git/config is left alone

_git_sync = _v057._base_sync.__globals__           # v0.4.2's git_sync module, which writes the two values
_base_git = _git_sync["_git"]


def _git_once(repo, *args):
    """git_sync._git(); a "config KEY VALUE" that would change nothing is not run."""
    if len(args) == 3 and args[0] == "config" and not args[1].startswith("-"):
        cp = subprocess.run(["git", "-C", str(repo), "config", "--local", "--get", args[1]], text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if cp.returncode == 0 and cp.stdout.rstrip("\n") == args[2]:
            return cp
    return _base_git(repo, *args)


_git_sync["_git"] = _git_once

# ------------------------------------------------- B. git's own housekeeping is let in again


def unlock_maintenance(c):
    """Remove objects/maintenance.lock when it is old and no git is at work in the checkout. It is an empty lock file."""
    repo = Path(c["repo"]).resolve()
    lock = repo / ".git/objects/maintenance.lock"
    try:
        made = lock.stat().st_mtime
    except OSError:
        return
    if time.time() - made < STALE_MAINTENANCE_SECONDS or _v057._git_at_work(repo):
        return
    lock.unlink(missing_ok=True)
    _log(c["root"], "maintenance-unlocked",
         lock_from=datetime.datetime.fromtimestamp(made, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
         packs=len(list((repo / ".git/objects/pack").glob("*.pack"))),
         next="git does its own housekeeping again after a fetch")


class Runner(_v058.Runner):
    """v0.5.8 Runner; before it looks at the queue, it sees that git can keep house."""

    def poll_git(self, force=False):
        if _v057._blocked is None:                 # another runner's checkout is not this one's to touch
            try:
                unlock_maintenance(self.c)
            except OSError as e:
                _log(self.c["root"], "error", error="removing a stale maintenance.lock: " + str(e))
        return super().poll_git(force)


_base_load_config = _v058.load_config


def load_config(path=None):
    c = _base_load_config(path)
    raw = json.loads(Path(path).read_text()) if path else {}
    held = raw.get("held_back", HELD_BACK)
    if not isinstance(held, list) or not all(isinstance(x, str) for x in held):
        raise ValueError("held_back must be a list of submission ids")
    c["held_back"] = held
    return c


# ------------------------------------------------- D. --status says what waits and why

_base_status = _v051.status


def _for_how_long(since):
    try:
        t = datetime.datetime.fromisoformat(since.replace("Z", "+00:00"))
        s = int((datetime.datetime.now(datetime.timezone.utc) - t).total_seconds())
        return f"{s // 60}m{s % 60:02d}s"
    except (AttributeError, ValueError, TypeError):
        return "?"


def _read(path):
    try:
        return path.read_text(errors="replace")
    except OSError:
        return ""


def status(c, lines=15):
    _base_status(c, lines)
    root = Path(c["root"])
    try:
        d = json.loads(_read(root / "runner-state.json"))
    except ValueError:
        d = {}
    print("summary: %s" % d.get("status", "no state file"))
    for w in d.get("slots") or []:
        print("  slot %s: %s, running %s" % (w.get("slot"), w.get("submission_id"), _for_how_long(w.get("since"))))
    if d.get("alone") and d.get("submission_id"):
        print("  alone: %s, running %s (%s)" % (d["submission_id"], _for_how_long(d.get("since")), d["alone"]))
    if "waiting" in d:
        print("  waiting: %s" % d["waiting"])
    for sid, why in sorted((d.get("held") or {}).items()):
        print("  held: %s: %s" % (sid, why))
    last = (_read(root / "queue.log").splitlines() or [""])[-1]
    try:
        e = json.loads(last)
    except ValueError:
        e = {}
    if e.get("event") == "error":
        print("  LAST ERROR at %s: %s" % (e.get("at"), e.get("error")))


for _m in (_v051, _v052, _v054, _v056, _v057, _v058):
    _m.Runner = Runner
    _m.load_config = load_config
_v051.status = status

for _name in dir(_v058):                           # everything else is v0.5.8's
    if not _name.startswith("__"):
        globals().setdefault(_name, getattr(_v058, _name))


def main(argv=None):
    return _v058.main(argv)


if __name__ == "__main__":
    sys.exit(main())
