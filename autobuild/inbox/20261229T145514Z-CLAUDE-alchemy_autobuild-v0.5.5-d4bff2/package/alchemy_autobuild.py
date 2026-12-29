#!/usr/bin/env python3
"""Alchemy Autobuild v0.5.5: three builds at once, each in rooms of its own.

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.

Extends v0.5.4 without modifying it. With "parallel": 1 the queue is v0.5.4's
own code, unchanged.

1. SLOTS. Up to three submissions run at the same time ("parallel", 1 to 8).
   Each runs in a process of its own, in a slot: <root>/slots/N with its own
   checkout of main (a clone that borrows the service checkout's objects), its
   own staging folder and its own /tmp. A slot's checkout is put back to main
   and swept before every run, so nothing one build leaves in the repository
   is seen by the next. Results reach main through one lock, one push at a time.

2. ROOMS. Each test command of a slot gets its own /tmp, /dev/shm, IPC and
   network (loopback only): sandbox_exec.py. Two builds can listen on the same
   port. "sandbox": "auto" (use them if this machine can build them), "off",
   or "required" (refuse to start if it cannot).

3. A FAIL IS NOT TAKEN FROM A SLOT. A build that fails in a slot writes
   nothing. When everything older has finished it runs again, alone, with the
   service's own checkout and no rooms: the conditions v0.5.4 gives every run.
   Only that verdict is written. So running three at once cannot make a FAIL
   that one at a time would not have made. ("confirm_failures": "exclusive";
   "in-turn" repeats it in a slot once everything older has finished; "off"
   takes the slot's word.) ZIPs from Downloads also run alone, as before.

4. WHAT WAITS FOR WHAT. A submission is held while something it needs is
   still waiting or running:
     - an older submission whose published folder name it mentions in its
       own files (packages/foo_v0.1-dev7 -> the word foo_v0.1-dev7);
     - an older submission that publishes to the same path;
     - whatever it names itself, in integration.json:
           "parallel": {"requires": ["foo_v0.1-dev7"]}
   Spheres are not held for a mention (Tom's rule: a sphere's tests do not
   need its package); they still go first, and rule 3 catches the few that do.
   integration.json may also say "parallel": {"network": true} (the tests need
   the real network) or {"exclusive": true} (run alone, as in v0.5.4).

5. WITHDRAWN. A submission whose branch carries
   autobuild/inbox/<id>/withdrawn.json (tools/alchemy_submit.py --withdraw)
   is not built. It gets a receipt with status WITHDRAWN and leaves the queue.
   One that is already running is finished; its result stands.

What happens is written to <root>/queue.log, one JSON line per event, and the
state file names every slot. --status shows both.

Config (config.json), all optional:
    parallel            3
    sandbox             "auto" | "off" | "required"
    confirm_failures    "exclusive" | "in-turn" | "off"
    hold_for_mentions   true; false: only rules "same path" and "requires" hold
    (and v0.5.4's spheres_first and end_leftovers)
"""
from __future__ import annotations

import fcntl
import importlib.util
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
import traceback
from contextlib import contextmanager
from pathlib import Path, PurePosixPath

HERE = Path(__file__).resolve().parent
VERSION = "0.5.5"
SANDBOX = HERE / "sandbox_exec.py"
WITHDRAWN = "withdrawn.json"
CONFIRM = ("exclusive", "in-turn", "off")
SANDBOX_MODES = ("auto", "off", "required")


def _packages_dir():
    """Where the earlier versions are: told, or beside this one, or in the service's own checkout."""
    told = os.environ.get("ALCHEMY_REPO_ROOT")
    root = os.environ.get("ALCHEMY_AUTOBUILD_ROOT") or Path.home() / "alchemy-autobuild"
    for d in ([Path(told) / "packages"] if told else []) + [HERE.parent, Path(root) / "repo/packages"]:
        if (d / "alchemy_autobuild_v0.5.4/alchemy_autobuild.py").is_file():
            return d
    return HERE.parent


V054_PATH = _packages_dir() / "alchemy_autobuild_v0.5.4" / "alchemy_autobuild.py"


def _load_v054():
    if not V054_PATH.is_file():
        raise RuntimeError("alchemy_autobuild_v0.5.4 dependency not found: " + str(V054_PATH))
    spec = importlib.util.spec_from_file_location("alchemy_autobuild_v054_base", V054_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


_v054 = _load_v054()
_v052 = _v054._v052
_v051 = _v054._v051
_v05 = _v054._v05
_v4 = _v054._v4
_v3 = _v054._v3
_inbox = _v054._inbox
_git = _v054._git
NotYet = _v054.NotYet


def _log(root, event, **kw):
    """One line in <root>/queue.log: what the queue did, and when."""
    rec = dict(at=_v3.iso(time.time_ns()), event=event)
    rec.update(kw)
    p = Path(root) / "queue.log"
    p.parent.mkdir(parents=True, exist_ok=True)
    with p.open("a", encoding="utf-8") as f:
        f.write(json.dumps(rec, sort_keys=True) + "\n")


# ---------------------------------------------------------- one push at a time

_LOCK_ROOT = None                                  # the service's root, also in a slot's process
_base_git = _v3.git


@contextmanager
def publish_lock():
    if _LOCK_ROOT is None:
        yield
        return
    Path(_LOCK_ROOT).mkdir(parents=True, exist_ok=True)
    with open(Path(_LOCK_ROOT) / "publish.lock", "w") as f:
        fcntl.flock(f, fcntl.LOCK_EX)
        try:
            yield
        finally:
            fcntl.flock(f, fcntl.LOCK_UN)


def git(c, *args, capture=False):
    """v0.3 git(); a push waits for the others and is tried again on top of what arrived meanwhile."""
    if args[:1] != ("push",):
        return _base_git(c, *args, capture=capture)
    with publish_lock():
        for _ in range(5):
            try:
                return _base_git(c, *args, capture=capture)
            except subprocess.CalledProcessError:
                _base_git(c, "pull", "--rebase", "origin", c["branch"])
        return _base_git(c, *args, capture=capture)


_v3.git = git

# ------------------------------------------------------------------ 5. withdrawn

_marker = {}                                       # (commit, id) -> the withdrawal, or None
_base_pending = _v3.git_pending_submissions


def withdrawal(c, sub):
    """What withdrawn.json on the submission's own branch says, or None."""
    if not isinstance(sub, _inbox.BranchSubmission):
        return None
    key = (sub.commit, sub.name)
    if key not in _marker:
        path = (PurePosixPath(sub.ready_path).parent / WITHDRAWN).as_posix()
        try:
            raw = _git(Path(c["repo"]), "show", f"{sub.commit}:{path}")
        except _inbox.BranchInboxError:
            _marker[key] = None
        else:
            try:
                doc = json.loads(raw)
                doc = doc if isinstance(doc, dict) else {}
            except ValueError:
                doc = {}
            _marker[key] = dict(withdrawn_by=str(doc.get("withdrawn_by") or "unknown"),
                                reason=str(doc.get("reason") or ""), withdrawn_at=str(doc.get("withdrawn_at") or ""))
    return _marker[key]


_SETTLE = None                                     # the running service sets this: the ids its slots are building


def git_pending_submissions(c):
    """v0.5's list without the withdrawn ones. Only the running service writes their receipts; --list-pending writes nothing."""
    subs = _base_pending(c)
    if _SETTLE is not None:
        settle_withdrawn(c, subs, _SETTLE)
    return [s for s in subs if withdrawal(c, s) is None]


_v3.git_pending_submissions = git_pending_submissions


def settle_withdrawn(c, subs, running=()):
    """Give every withdrawn submission its receipt. Returns their ids."""
    paths, names = [], []
    for sub in subs:
        w = withdrawal(c, sub)
        if w is None or sub.name in running:
            continue
        rel = Path(c["git_receipts"]) / (sub.name + ".json")
        _v3.write_json(Path(c["repo"]) / rel, dict(
            schema=_v3.GIT_RECEIPT_SCHEMA, submission_id=sub.name, status="WITHDRAWN",
            source_branch=sub.branch_name, source_commit=sub.commit, **w))
        paths.append(str(rel))
        names.append(sub.name)
        _log(c["root"], "withdrawn", submission_id=sub.name, **w)
    if paths:
        _v3.commit_push(c, paths, "autobuild: withdrawn " + (names[0] if len(names) == 1 else f"{len(names)} submissions"))
    return names


# ------------------------------------------------------------ 4. what waits for what

_facts = {}                                        # (commit, id) -> what integration.json says
_mention = {}                                      # (commit, id, word) -> does it say the word?


def facts(c, sub):
    """What a waiting submission will publish, and what it asks for."""
    if not isinstance(sub, _inbox.BranchSubmission):
        return dict(local=True, sphere=False, path=None, word=None, requires=[], network=False, exclusive=True, root=None)
    key = (sub.commit, sub.name)
    if key not in _facts:
        f = dict(local=False, sphere=False, path=None, word=None, requires=[], network=False, exclusive=False, root=None)
        try:
            ready = _inbox.read_ready(Path(c["repo"]), sub)
            root = (PurePosixPath(sub.ready_path).parent / ready.get("package_path", "package")).as_posix()
            m = json.loads(_git(Path(c["repo"]), "show", f"{sub.commit}:{root}/integration.json"))
            f["root"] = root
            tree = (m.get("publish") or {}).get("tree") or {}
            if isinstance(tree.get("path"), str) and tree["path"]:
                p = PurePosixPath(tree["path"])
                f.update(path=p.as_posix(), word=p.name, sphere=p.parts[0] == "spheres")
            par = m.get("parallel") if isinstance(m.get("parallel"), dict) else {}
            f["requires"] = [PurePosixPath(x).name for x in par.get("requires", []) if isinstance(x, str) and x]
            f["network"] = par.get("network") is True
            f["exclusive"] = par.get("exclusive") is True
        except Exception:
            pass                                   # its own run will say what is wrong with it
        _facts[key] = f
    return _facts[key]


def _whole_word(word, text):
    """foo_v0.1-dev4 is not in foo_v0.1-dev46, and foo_v0.5 is not in foo_v0.5.1."""
    return re.search(r"(?<![0-9A-Za-z])" + re.escape(word) + r"(?![0-9A-Za-z]|[._-][0-9A-Za-z])", text) is not None


def mentions(c, sub, f, words):
    """Which of these words the submission's own files say."""
    if f["root"] is None:
        return set()
    new = [w for w in words if (sub.commit, sub.name, w) not in _mention]
    if new:
        cmd = ["git", "-C", str(c["repo"]), "grep", "-h", "-I", "-F"]
        for w in new:
            cmd += ["-e", w]
        cp = subprocess.run(cmd + [sub.commit, "--", f["root"]], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        text = cp.stdout.decode("utf-8", errors="replace") if cp.returncode in (0, 1) else ""
        for w in new:
            _mention[(sub.commit, sub.name, w)] = _whole_word(w, text)
    return {w for w in words if _mention[(sub.commit, sub.name, w)]}


def held_by(c, waiting, by_mention=True):
    """{id: (id it waits for, why)} for the submissions that must not start yet. waiting is oldest first."""
    fs = [facts(c, s) for s in waiting]
    out = {}
    for i, (s, f) in enumerate(zip(waiting, fs)):
        if f["local"]:
            continue
        for j, (d, g) in enumerate(zip(waiting, fs)):
            if d is s or g["word"] is None:
                continue
            if g["word"] in f["requires"] or (g["path"] and g["path"] in f["requires"]):
                out[s.name] = (d.name, "requires " + g["word"])
                break
            if j < i and g["path"] == f["path"]:
                out[s.name] = (d.name, "publishes to the same path")
                break
        if s.name in out or f["sphere"] or not by_mention:
            continue
        older = {g["word"]: d.name for d, g in zip(waiting[:i], fs[:i]) if g["word"] and g["word"] != f["word"]}
        said = mentions(c, s, f, sorted(older)) if older else set()
        if said:
            word = sorted(said)[0]
            out[s.name] = (older[word], "mentions " + word)
    return out


# ------------------------------------------------------------------- 2. rooms


def sandbox_probe(root):
    """(can this machine build the rooms?, why not)."""
    tmp = Path(root) / "slots" / "probe-tmp"
    try:
        tmp.mkdir(parents=True, exist_ok=True)
        cp = subprocess.run([sys.executable, str(SANDBOX), "--tmp", str(tmp), "--probe"],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=30)
    except Exception as e:
        return False, f"{type(e).__name__}: {e}"
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    if cp.returncode == 0:
        return True, ""
    return False, (cp.stderr.strip().splitlines() or ["exit %d" % cp.returncode])[-1]


_ROOMS = None                                      # set in a slot's process: the front of every test command
_run_v054 = _v054.run


def run_in_rooms(argv, cwd=None, env=None, timeout=None):
    """v0.5.4 run(); in a slot, the command is started through sandbox_exec.py."""
    if _ROOMS is None:
        return _run_v054(argv, cwd, env, timeout)
    r = _run_v054(_ROOMS + list(argv), cwd, env, timeout)
    r["argv"] = argv
    r["rooms"] = "own /tmp, /dev/shm, IPC" + ("" if "--host-network" in _ROOMS else ", network (loopback only)")
    return r


_v4._base_run = run_in_rooms

# ------------------------------------------------------------- 1. a slot's process


def _sub_to_json(sub):
    if isinstance(sub, _inbox.BranchSubmission):
        return dict(kind="branch", name=sub.name, branch_name=sub.branch_name, branch_ref=sub.branch_ref,
                    commit=sub.commit, ready_path=sub.ready_path)
    raise ValueError("only branch submissions run in slots")


def prepare_slot(c, slot):
    """The slot's own checkout of main, clean. Returns (slot root, its repository, what was swept out)."""
    try:
        return _prepare_slot(c, slot)
    except (subprocess.CalledProcessError, OSError):
        # a checkout that a stopped service left half done: make it new, once
        shutil.rmtree(Path(c["root"]) / "slots" / str(slot) / "repo", ignore_errors=True)
        return _prepare_slot(c, slot)


def _prepare_slot(c, slot):
    slot_root = Path(c["root"]) / "slots" / str(slot)
    repo = slot_root / "repo"
    control, branch = Path(c["repo"]), c["branch"]
    ref = f"refs/remotes/origin/{branch}"
    slot_root.mkdir(parents=True, exist_ok=True)
    for d in ("staging", "tmp"):
        shutil.rmtree(slot_root / d, ignore_errors=True)
        (slot_root / d).mkdir()

    def g(*args):
        return subprocess.run(["git", "-C", str(repo), *args], check=True, text=True,
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout

    if not (repo / ".git").is_dir():
        shutil.rmtree(repo, ignore_errors=True)
        subprocess.run(["git", "clone", "--shared", "--no-checkout", str(control), str(repo)], check=True,
                       text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        g("remote", "set-url", "origin", str(c["repo_url"]))
    else:
        # only this process works here, so a lock or a rebase that is still there was left by one that was stopped
        (repo / ".git" / "index.lock").unlink(missing_ok=True)
        subprocess.run(["git", "-C", str(repo), "rebase", "--abort"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    g("config", "user.name", c["git_name"])
    g("config", "user.email", c["git_email"])
    g("config", "gc.auto", "0")
    g("fetch", str(control), f"+{ref}:{ref}")
    swept = g("status", "--porcelain").splitlines() if (repo / ".git" / "index").is_file() else []
    g("checkout", "-q", "-f", "-B", branch, ref)
    g("reset", "-q", "--hard", ref)
    g("clean", "-q", "-f", "-d", "-x")
    return slot_root, repo, swept


def worker(job_path):
    """Run one submission in its slot. What came of it goes to <slot>/outcome.json."""
    global _LOCK_ROOT, _ROOMS
    job = json.loads(Path(job_path).read_text())
    c = dict(job["config"])
    for k in ("root", "downloads", "repo"):
        c[k] = Path(c[k])
    slot_root = Path(c["root"]) / "slots" / str(job["slot"])
    outcome = slot_root / "outcome.json"
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))    # so a test in progress is ended with its leftovers
    _LOCK_ROOT = c["root"]
    s = job["sub"]
    try:
        slot_root, repo, swept = prepare_slot(c, job["slot"])
        mine = dict(c, root=slot_root, repo=repo)
        os.environ["TMPDIR"] = str(slot_root / "tmp")
        if job["rooms"]:
            _ROOMS = [sys.executable, str(SANDBOX), "--tmp", str(slot_root / "tmp"), "--keep", str(c["root"])]
            if job["network"]:
                _ROOMS.append("--host-network")
            _ROOMS.append("--")
        _v054._AHEAD = bool(job["provisional"])
        _v054._END_LEFTOVERS = bool(c.get("end_leftovers", True))
        sub = _inbox.BranchSubmission(s["name"], s["branch_name"], s["branch_ref"], s["commit"], s["ready_path"])
        _v3.state(mine, job["start_ns"], "git-running", submission_id=sub.name, since=_v3.iso(time.time_ns()),
                  slot=job["slot"], provisional=bool(job["provisional"]), rooms=bool(job["rooms"]), swept=len(swept))
        try:
            r = _v3.integrate_git_submission(mine, sub, job["start_ns"])
        except NotYet as e:
            _v3.write_json(outcome, dict(submission_id=sub.name, status="NOT_YET", failed=[str(x) for x in e.args[0]], swept=swept))
            return 0
        _v3.write_json(outcome, dict(submission_id=sub.name, status=r["status"], run_id=r["run_id"], swept=swept))
        return 0
    except BaseException as e:
        _v3.write_json(outcome, dict(submission_id=s["name"], status="CRASH",
                                     error=f"{type(e).__name__}: {e}", trace=traceback.format_exc()[-4000:]))
        return 70


# ------------------------------------------------------------------- the queue


class Runner(_v054.Runner):
    """v0.5.4 Runner; submissions that do not wait for each other run side by side."""

    def __init__(self, c, start_ns=None):
        global _LOCK_ROOT, _SETTLE
        super().__init__(c, start_ns)
        _LOCK_ROOT = c["root"]
        self.tree_bytes = None
        self.refused = set()
        self.parallel = int(c.get("parallel", 3))
        self.confirm = c.get("confirm_failures", "exclusive")
        self.running = _SETTLE = {}                # id -> its slot and process
        self.crashed = {}                          # id -> how often its slot process died without a verdict
        self.zip_first_seen, self.zip_next_look, self.zip_waiting = {}, 0.0, False
        self.said = None
        self.rooms, self.rooms_why = False, "switched off"
        if c.get("sandbox", "auto") != "off" and self.parallel > 1:
            self.rooms, self.rooms_why = sandbox_probe(c["root"])
            if not self.rooms and c.get("sandbox") == "required":
                raise RuntimeError("sandbox is required and cannot be built here: " + self.rooms_why)
        _v3.state(c, self.start_ns, "started", intake="all-post-start-zips-oldest-first/" + VERSION, **self._settings())
        _log(c["root"], "started", version=VERSION, **self._settings())

    def _settings(self):
        return dict(parallel=self.parallel, confirm_failures=self.confirm, rooms=self.rooms,
                    rooms_unavailable=None if self.rooms else self.rooms_why,
                    spheres_first=bool(self.c.get("spheres_first", True)))

    # ---- slots

    def _start(self, sub, slot, provisional, network):
        slot_root = Path(self.c["root"]) / "slots" / str(slot)
        slot_root.mkdir(parents=True, exist_ok=True)
        (slot_root / "outcome.json").unlink(missing_ok=True)
        job = dict(slot=slot, sub=_sub_to_json(sub), provisional=provisional, rooms=self.rooms, network=network,
                   start_ns=self.start_ns,
                   config={k: (str(v) if isinstance(v, Path) else v) for k, v in self.c.items()})
        _v3.write_json(slot_root / "job.json", job)
        with open(slot_root / "worker.log", "w") as log:
            p = subprocess.Popen([sys.executable, str(Path(__file__).resolve()), "--worker", str(slot_root / "job.json")],
                                 stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
        self.running[sub.name] = dict(slot=slot, proc=p, since=_v3.iso(time.time_ns()), provisional=provisional)
        _log(self.c["root"], "start", submission_id=sub.name, slot=slot, provisional=provisional, rooms=self.rooms)

    def _slot_usable(self, n):
        """A slot that has its checkout, or room on the disk to make one."""
        root = Path(self.c["root"])
        if (root / "slots" / str(n) / "repo" / ".git").is_dir():
            return True
        if self.tree_bytes is None:
            cp = subprocess.run(["git", "-C", str(self.c["repo"]), "ls-tree", "-r", "-l", "HEAD"],
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            sizes = [line.split(None, 4)[3] for line in cp.stdout.splitlines()]
            self.tree_bytes = sum(int(x) for x in sizes if x.isdigit())
        being_made = sum(1 for w in self.running.values()
                         if not (root / "slots" / str(w["slot"]) / "repo" / ".git" / "index").is_file())
        need = int(self.tree_bytes * 1.25) + (1 << 30)
        free = shutil.disk_usage(root).free - being_made * need
        if free >= need:
            return True
        if n not in self.refused:
            self.refused.add(n)
            _log(root, "slot-refused", slot=n, why="not enough room on the disk for its checkout",
                 needs_bytes=need, free_bytes=free)
        return False

    def _reap(self, out, tried):
        done = [(sid, w) for sid, w in self.running.items() if w["proc"].poll() is not None]
        for sid, w in done:
            del self.running[sid]
            slot_root = Path(self.c["root"]) / "slots" / str(w["slot"])
            try:
                o = json.loads((slot_root / "outcome.json").read_text())
            except (OSError, ValueError):
                o = dict(status="CRASH", error="slot process ended with %s and no outcome" % w["proc"].returncode)
            if o.get("swept"):
                _log(self.c["root"], "slot-swept", slot=w["slot"], before=sid, left_in_checkout=o["swept"][:20])
            if o["status"] == "NOT_YET":
                self.not_yet.add(sid)
                _log(self.c["root"], "not-yet", submission_id=sid, slot=w["slot"], failed=o.get("failed"),
                     next="runs again when everything older has finished; only that verdict is written")
            elif o["status"] == "CRASH":
                self.crashed[sid] = self.crashed.get(sid, 0) + 1
                _log(self.c["root"], "slot-crash", submission_id=sid, slot=w["slot"], error=o.get("error"))
            else:
                tried.add(sid)
                out.append((sid, o["status"]))
                _log(self.c["root"], "finish", submission_id=sid, slot=w["slot"], status=o["status"], run_id=o.get("run_id"))
        return bool(done)

    def stop_slots(self):
        """End every slot process, and what it started."""
        for w in self.running.values():
            try:
                os.killpg(w["proc"].pid, signal.SIGTERM)
            except OSError:
                pass
        until = time.monotonic() + 10
        for w in self.running.values():
            try:
                w["proc"].wait(timeout=max(0.1, until - time.monotonic()))
            except subprocess.TimeoutExpired:
                try:
                    os.killpg(w["proc"].pid, signal.SIGKILL)
                except OSError:
                    pass
                w["proc"].wait()
        self.running.clear()

    # ---- ZIPs keep running alone

    def poll_downloads(self):
        if self.running:
            return []                              # not beside the slots: poll_git takes it when they are empty
        return super().poll_downloads()

    def _zip_waits(self):
        now = time.monotonic()
        if now < self.zip_next_look:
            return self.zip_waiting
        self.zip_next_look = now + self.c["poll"]
        self.zip_waiting = self._zip_waits_now(now)
        return self.zip_waiting

    def _zip_waits_now(self, now):
        for z, st in _v051.candidates(self.c["downloads"], self.start_ns):
            fp = (str(z), st.st_mtime_ns, st.st_ctime_ns, st.st_size)
            if fp in self.handled:
                continue
            if now - self.zip_first_seen.setdefault(fp, now) < 120:    # one that never becomes whole does not stop the queue
                return True
        return False

    # ---- the queue

    def _alone(self, sub, out, tried, why):
        """v0.5.4's own way: in this process, in the service's checkout, nothing else running."""
        _v3.sync_repo(self.c)
        _v3.state(self.c, self.start_ns, "git-running", submission_id=sub.name, since=_v3.iso(time.time_ns()), alone=why)
        _log(self.c["root"], "start", submission_id=sub.name, slot=None, alone=why)
        _v054._AHEAD = False
        r = _v3.integrate_git_submission(self.c, sub, self.start_ns)
        tried.add(sub.name)
        self.not_yet.discard(sub.name)
        out.append((sub.name, r["status"]))
        _log(self.c["root"], "finish", submission_id=sub.name, slot=None, status=r["status"], run_id=r["run_id"])

    def _say(self, waiting, held):
        said = dict(
            slots=[dict(slot=w["slot"], submission_id=sid, since=w["since"], provisional=w["provisional"])
                   for sid, w in sorted(self.running.items(), key=lambda x: x[1]["slot"])],
            waiting=len([s for s in waiting if s.name not in self.running]),
            held={k: f"{v[1]}: waits for {v[0]}" for k, v in held.items() if k not in self.running},
            not_yet=sorted(self.not_yet & {s.name for s in waiting}))
        if said != self.said:
            self.said = said
            _v3.state(self.c, self.start_ns, "git-running" if said["slots"] else "git-waiting", **said, **self._settings())

    def poll_git(self, force=False):
        if self.parallel <= 1:
            return super().poll_git(force)         # v0.5.4's queue, as it is
        if not self.c.get("git_intake", True):
            return []
        if not force and not self.running and time.monotonic() < self.next_git_poll:
            return []
        c, out, tried = self.c, [], set()
        waiting, held, look_again = [], {}, 0.0
        try:
            while True:
                changed = self._reap(out, tried)
                now = time.monotonic()
                if changed or now >= look_again:
                    _v3.sync_repo(c)
                    waiting = [s for s in _v3.git_pending_submissions(c) if s.name not in tried]
                    held = held_by(c, waiting, c.get("hold_for_mentions", True))
                    look_again = now + c["git_poll"]
                todo = [s for s in waiting if s.name not in self.running]
                if not todo and not self.running:
                    break
                started = False
                if self._zip_waits():
                    if not self.running:
                        self.poll_downloads()      # twice: it looks, then it takes what has not changed
                        self.poll_downloads()
                        look_again = 0.0
                        time.sleep(0.2)
                        continue
                elif todo:
                    first = waiting[0]
                    f0 = facts(c, first)
                    alone = None
                    if first.name not in self.running:
                        if f0["local"]:
                            alone = "submission in main's own inbox"
                        elif f0["exclusive"]:
                            alone = "asks to run alone"
                        elif self.crashed.get(first.name, 0) >= 2:
                            alone = "its slot process died twice"
                        elif first.name in self.not_yet and self.confirm == "exclusive":
                            alone = "failed in a slot; this run is the one that counts"
                    if alone:
                        if not self.running:
                            self._alone(first, out, tried, alone)
                            look_again = 0.0
                            continue
                    else:
                        started = self._fill(todo, first, held)
                    if not started and not self.running and not alone:
                        # nothing may start and nothing runs: the oldest goes, alone, so the queue cannot stand still
                        self._alone(todo[0], out, tried, "nothing else could start")
                        look_again = 0.0
                        continue
                self._say(waiting, held)
                if not started:
                    time.sleep(0.2)
            self.poll_downloads()
            if self.said is not None:
                self.said = None
                _v3.state(c, self.start_ns, "git-idle", finished=[list(x) for x in out[-10:]], **self._settings())
        except Exception as e:
            _v3.state(c, self.start_ns, "git-sync-error", error=str(e), slots_still_running=sorted(self.running))
            _log(c["root"], "error", error=str(e))
            out.append(("git-sync", "ERROR: " + str(e)))
        except BaseException:
            self.stop_slots()                      # the service is being stopped
            raise
        self.next_git_poll = time.monotonic() + c["git_poll"]
        return out

    def _fill(self, todo, first, held):
        """Start what may start in the free slots. True if something was started."""
        c = self.c
        free = [n for n in range(1, self.parallel + 1)
                if n not in {w["slot"] for w in self.running.values()} and self._slot_usable(n)]
        if not free:
            return False
        order = todo
        if c.get("spheres_first", True):
            order = [s for s in todo if facts(c, s)["sphere"]] + [s for s in todo if not facts(c, s)["sphere"]]
        started = False
        for sub in order:
            if not free:
                break
            f = facts(c, sub)
            is_first = sub is first
            if f["local"] or f["exclusive"] or self.crashed.get(sub.name, 0) >= 2 or sub.name in held:
                continue
            if sub.name in self.not_yet and not (is_first and self.confirm != "exclusive"):
                continue                           # it waits for its turn
            if self.confirm == "exclusive":
                provisional = True
            elif self.confirm == "in-turn":
                provisional = not is_first
            else:
                provisional = f["sphere"] and not is_first
            self._start(sub, free.pop(0), provisional, f["network"])
            started = True
        return started


# ------------------------------------------------------------------ settings

_base_load_config = _v054.load_config


def load_config(path=None):
    c = _base_load_config(path)
    raw = json.loads(Path(path).read_text()) if path else {}
    n = raw.get("parallel", 3)
    if isinstance(n, bool) or not isinstance(n, int) or not 1 <= n <= 8:
        raise ValueError("parallel must be a whole number from 1 to 8")
    c["parallel"] = n
    c["sandbox"] = raw.get("sandbox", "auto")
    if c["sandbox"] not in SANDBOX_MODES:
        raise ValueError("sandbox must be one of: " + ", ".join(SANDBOX_MODES))
    c["confirm_failures"] = raw.get("confirm_failures", "exclusive")
    if c["confirm_failures"] not in CONFIRM:
        raise ValueError("confirm_failures must be one of: " + ", ".join(CONFIRM))
    c["hold_for_mentions"] = raw.get("hold_for_mentions", True)
    if not isinstance(c["hold_for_mentions"], bool):
        raise ValueError("hold_for_mentions must be true or false")
    return c


_base_status = _v051.status


def status(c, lines=15):
    _base_status(c, lines)
    root = Path(c["root"])
    log = root / "queue.log"
    print("queue.log (last %d):" % lines, log)
    for line in (log.read_text().splitlines()[-lines:] if log.is_file() else ["(empty)"]):
        print("  " + line)
    for st in sorted(root.glob("slots/*/runner-state.json")):
        d = json.loads(st.read_text())
        print("slot %s: %s %s since %s" % (st.parent.name, d.get("status"), d.get("submission_id"), d.get("since")))


# v0.5.1 loop() and main() build Runner, config and status through their module globals.
for _m in (_v051, _v052, _v054):
    _m.Runner = Runner
    _m.load_config = load_config
_v051.status = status

loop = _v051.loop
list_pending = _v051.list_pending
process_zip = _v051.process_zip
classify = _v051.classify
candidates = _v051.candidates
zip_mode = _v052.zip_mode
pending_submissions = _v054.pending_submissions
is_sphere = _v054.is_sphere


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if argv[:1] == ["--worker"]:
        return worker(argv[1])
    return _v051.main(argv)


if __name__ == "__main__":
    sys.exit(main())
