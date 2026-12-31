"""Alchemy Autobuild v0.5.10 acceptance: the dropped submission, config, the stale lock, runner.lock and --status.

Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31.

Real runner, real git, a real local Git remote; the harness is v0.5.6's. Point AUTOBUILD_UNDER_TEST at v0.5.8's
alchemy_autobuild.py to see what differs.
"""
import importlib.util
import json
import os
import subprocess
import sys
import time
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
os.environ.setdefault("AUTOBUILD_UNDER_TEST", str(HERE.parent / "alchemy_autobuild.py"))
PACKAGES = Path(os.environ.get("ALCHEMY_REPO_ROOT") or HERE.parents[2]) / "packages"
_spec = importlib.util.spec_from_file_location("v056_harness_510", PACKAGES / "alchemy_autobuild_v0.5.6/tests/test_parallel.py")
h = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(h)
git, package, SCRIPT = h.git, h.package, h.SCRIPT


class Base(h.Case):
    def setUp(self):
        super().setUp()
        self.repo, self.procs = self.root / "repo", []

    def tearDown(self):
        for p in self.procs:
            p.kill()
            p.communicate()
        super().tearDown()

    def sparse(self, name):
        """As on 12 Dec: main has an old ready.json, and the new branch's tree does not have it."""
        ready = {"schema": "alchemy.autobuild.git-submission/0.1", "package_path": "package", "submitted_by": "T"}
        old = "20250101T000000Z-T-old-v0.1-000000"
        git("checkout", "-q", "--detach", self.base, cwd=self.seed)
        d = self.seed / "autobuild/inbox" / old
        d.mkdir(parents=True)
        (d / "ready.json").write_text(json.dumps(dict(ready, submission_id=old), indent=1))
        (self.seed / "autobuild/receipts").mkdir(parents=True)
        (self.seed / f"autobuild/receipts/{old}.json").write_text("{}\n")
        git("add", ".", cwd=self.seed)
        git("commit", "-q", "-m", "old", cwd=self.seed)
        git("push", "-q", "origin", "HEAD:main", cwd=self.seed)
        git("rm", "-q", "-r", ".", cwd=self.seed)
        sid = f"20260101T000000Z-T-{name}-v0.1-000000"
        d = self.seed / "autobuild/inbox" / sid
        for rel, data in package(name).items():
            p = d / "package" / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(data)
        (d / "ready.json").write_text(json.dumps(dict(ready, submission_id=sid), indent=1))
        git("add", ".", cwd=self.seed)
        git("commit", "-q", "-m", sid, cwd=self.seed)
        git("push", "-q", "origin", "HEAD:refs/heads/autobuild-submit/" + sid, cwd=self.seed)
        seen = git("diff", "--name-status", "HEAD~1", "HEAD", "--", "autobuild/inbox", cwd=self.seed)
        self.assertRegex(seen, r"(?m)^R\d+\t.*ready\.json\t.*ready\.json$")     # git does call it a rename
        return sid


class Dropped(Base):
    def test_a_ready_json_that_git_calls_a_rename_is_built(self):
        r = self.runner()
        sid = self.sparse("sparse")
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"sparse": "PASS"}, self.log("error"))
        self.assertIsNotNone(self.main_file(f"autobuild/receipts/{sid}.json"))
        self.assertIsNotNone(self.main_file("packages/sparse_v0.1/README.md"))
        self.assertIsNotNone(self.main_file("README.md"))                          # main lost nothing

    def test_one_that_is_held_back_is_said_and_not_built(self):
        r = self.runner(held_back=["20260101T000000Z-T-sparse-v0.1-000000"])
        sid = self.sparse("sparse")
        for _ in range(3):
            self.assertEqual(r.poll_git(force=True), [])
        self.assertIsNone(self.main_file(f"autobuild/receipts/{sid}.json"))
        self.assertEqual([x["submission_id"] for x in self.log("held-back")], [sid])


class Config(Base):
    def test_ten_syncs_do_not_write_config(self):
        r = self.runner()
        self.assertEqual(r.poll_git(force=True), [])
        conf = self.repo / ".git/config"
        os.utime(conf, (1, 1))
        for _ in range(10):
            self.assertEqual(r.poll_git(force=True), [])
        self.assertEqual(conf.stat().st_mtime, 1)
        self.assertEqual(git("config", "user.name", cwd=self.repo), "Alchemy Autobuild")

    def test_a_wrong_value_is_put_right(self):
        r = self.runner()
        r.poll_git(force=True)
        git("config", "user.name", "somebody", cwd=self.repo)
        r.poll_git(force=True)
        self.assertEqual(git("config", "user.name", cwd=self.repo), "Alchemy Autobuild")


class Maintenance(Base):
    def lock(self, age):
        p = self.repo / ".git/objects/maintenance.lock"
        p.write_bytes(b"")
        t = time.time() - age
        os.utime(p, (t, t))
        return p

    def ready(self):
        r = self.runner()
        r.poll_git(force=True)
        git("config", "maintenance.auto", "false", cwd=self.repo)     # so that no git of its own takes the lock meanwhile
        git("config", "gc.auto", "0", cwd=self.repo)
        return r

    def test_git_skips_its_housekeeping_while_the_lock_lies_there(self):
        self.ready()
        self.lock(0)
        cp = subprocess.run(["git", "-C", str(self.repo), "maintenance", "run", "--no-quiet", "--task=gc"], text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertIn("lock file", cp.stderr)                                      # what auto maintenance says nothing about

    def test_a_stale_lock_is_removed_and_said_and_the_queue_goes_on(self):
        r = self.ready()
        lock = self.lock(7200)
        self.submit("a", package("a"))
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"a": "PASS"}, self.log("error"))
        self.assertFalse(lock.exists())
        self.assertEqual(len(self.log("maintenance-unlocked")), 1, self.log())

    def test_a_fresh_lock_is_left(self):
        r = self.ready()
        lock = self.lock(60)
        r.poll_git(force=True)
        self.assertTrue(lock.exists())
        self.assertEqual(self.log("maintenance-unlocked"), [])

    def test_an_old_lock_is_left_while_git_works_there(self):
        r = self.ready()
        lock = self.lock(7200)
        busy = subprocess.Popen(["git", "-C", str(self.repo), "cat-file", "--batch"], stdin=subprocess.PIPE,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.procs.append(busy)
        busy.stdin.write(b"nothing\n")
        busy.stdin.flush()
        self.assertIn(b"missing", busy.stdout.readline())                          # git is up and at work there
        r.poll_git(force=True)
        self.assertTrue(lock.exists())


class LockAndStatus(Base):
    def start(self):
        state = self.root / "runner-state.json"
        state.unlink(missing_ok=True)
        p = subprocess.Popen([sys.executable, str(SCRIPT), "--config", str(self.tmp / "config.json")],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, text=True, start_new_session=True)
        self.procs.append(p)
        self.wait(state.is_file)
        return p

    def wait(self, what, seconds=60):
        until = time.monotonic() + seconds
        while not what():
            self.assertLess(time.monotonic(), until, "it did not happen in time")
            time.sleep(0.05)

    def ask(self):
        return subprocess.run([sys.executable, str(SCRIPT), "--config", str(self.tmp / "config.json"), "--status"],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=60).stdout

    def test_the_lock_names_this_version_and_status_names_the_slot(self):
        self.config()
        self.start()
        self.wait((self.root / "runner.lock").is_file)
        self.assertIn(", v0.5.10, ", (self.root / "runner.lock").read_text())
        sid = self.submit("slow", package("slow", script="sleep 8\n"))
        said = ""

        def named():
            nonlocal said
            said = self.ask()
            return f"slot 1: {sid}, running " in said

        self.wait(named)
        self.assertIn("waiting: 0", said)
        self.wait(lambda: len(self.results().get("slow", [])) == 1)

    def test_status_gives_the_last_error(self):
        self.config()
        (self.root / "queue.log").write_text(json.dumps({"at": "2026-01-01T00:00:00.000Z", "event": "error",
                                                         "error": "bad object refs/x"}) + "\n")
        self.assertIn("LAST ERROR at 2026-01-01T00:00:00.000Z: bad object refs/x", self.ask())


if __name__ == "__main__":
    unittest.main()
