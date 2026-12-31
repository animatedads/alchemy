"""Alchemy Autobuild v0.5.8 acceptance: a checkout that a crash of the machine has damaged mends itself.

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31.

Real runner, real git, a real local Git remote; the harness is v0.5.6's. Each test damages the service's checkout
the way a machine that goes down in the middle of a write does, and then asks for a build. Point
AUTOBUILD_UNDER_TEST at v0.5.7's alchemy_autobuild.py to see what differs.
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
_spec = importlib.util.spec_from_file_location("v056_harness", PACKAGES / "alchemy_autobuild_v0.5.6/tests/test_parallel.py")
h = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(h)
git, package, SCRIPT = h.git, h.package, h.SCRIPT


class Base(h.Case):
    def setUp(self):
        super().setUp()
        self.repo = self.root / "repo"
        self.dot = self.repo / ".git"

    def ready(self, **more):
        """A runner whose checkout exists and has built one submission."""
        r = self.runner(**more)
        self.submit("first", package("first"))
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"first": "PASS"})
        return r

    def builds(self, name="after"):
        sid = self.submit(name, package(name))
        self.assertEqual(self.verdicts(self.r.poll_git(force=True)), {name: "PASS"}, self.log("error"))
        self.assertIsNotNone(self.main_file(f"autobuild/receipts/{sid}.json"))
        return sid

    def righted(self):
        x = self.log("checkout-put-right")
        self.assertEqual(len(x), 1, self.log())
        return x[0]

    def at_github(self):
        self.assertEqual(git("rev-parse", "main", cwd=self.repo), git("rev-parse", "main", cwd=self.remote))
        self.assertEqual(git("symbolic-ref", "--short", "HEAD", cwd=self.repo), "main")
        self.assertEqual(git("status", "--porcelain", "-uno", cwd=self.repo), "")
        self.assertEqual(subprocess.run(["git", "-C", str(self.repo), "rev-list", "--no-walk", "--all"],
                                        stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True).stderr, "")


class Refs(Base):
    def test_an_empty_file_for_a_new_branch_as_on_31_dec(self):
        self.ready()
        sid = self.submit("android", package("android"))
        ref = self.dot / "refs/remotes/origin/autobuild-submit" / sid
        ref.parent.mkdir(parents=True, exist_ok=True)
        ref.write_bytes(b"")                                               # the file is there; what git wrote is not
        fetch = subprocess.run(["git", "-C", str(self.repo), "fetch", "origin", "+refs/heads/main:refs/remotes/origin/main"],
                               text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertEqual(fetch.returncode, 1)                              # what the build host answered for 54 minutes
        self.assertIn("bad object refs/remotes/origin/autobuild-submit/" + sid, fetch.stderr)
        self.assertEqual(self.verdicts(self.r.poll_git(force=True)), {"android": "PASS"}, self.log("error"))
        self.assertEqual(self.log("error"), [])
        said = self.righted()
        self.assertIn(f"refs/remotes/origin/autobuild-submit/{sid} was empty, and the next fetch writes it again", said["found"])
        self.assertEqual(said["kept"], [])                                 # there was nothing in it to keep
        self.assertEqual(ref.read_text().strip(), git("rev-parse", "refs/heads/autobuild-submit/" + sid, cwd=self.remote))
        self.at_github()

    def test_a_ref_file_with_something_else_in_it_is_kept(self):
        self.ready()
        ref = self.dot / "refs/remotes/origin/elsewhere"
        ref.write_bytes(b"\0\0\0\0half a sector of something\n")
        self.builds()
        said = self.righted()
        self.assertIn("refs/remotes/origin/elsewhere was not a ref", said["found"][0])
        self.assertEqual(len(said["kept"]), 1)
        self.assertIn(b"half a sector", (Path(said["kept"][0]) / "refs/remotes/origin/elsewhere").read_bytes())
        self.assertFalse(ref.exists())
        self.at_github()

    def test_the_branch_itself_is_put_back_from_its_own_log(self):
        self.ready()
        was = git("rev-parse", "main", cwd=self.repo)
        (self.dot / "refs/heads/main").write_bytes(b"")
        self.builds()
        self.assertIn(f"refs/heads/main was empty, put back at {was[:10]}", self.righted()["found"])
        self.at_github()

    def test_the_branch_and_its_log_both_lost(self):
        self.ready()
        (self.dot / "refs/heads/main").write_bytes(b"")
        (self.dot / "logs/refs/heads/main").write_bytes(b"")
        self.builds()
        self.assertIn("refs/heads/main was empty, put back at", self.righted()["found"][0])
        self.at_github()

    def test_a_ref_to_an_object_that_is_not_there(self):
        self.ready()
        (self.dot / "refs/remotes/origin/ghost").write_text("1234567890123456789012345678901234567890\n")
        self.builds()
        self.assertIn("refs/remotes/origin/ghost pointed at an object that is not there", self.righted()["found"][0])
        self.at_github()

    def test_many_at_once(self):
        self.ready()
        for i in range(30):
            (self.dot / f"refs/remotes/origin/lost-{i}").write_bytes(b"")
        self.builds()
        self.assertEqual(len(self.righted()["found"]), 30)
        self.at_github()


class OtherFiles(Base):
    def test_head_is_empty(self):
        self.ready()
        (self.dot / "HEAD").write_bytes(b"")
        self.builds()
        self.assertIn("HEAD was empty", self.righted()["found"])
        self.at_github()

    def test_config_is_empty(self):
        self.ready()
        (self.dot / "config").write_bytes(b"")
        self.builds()
        self.assertIn("config was empty", self.righted()["found"])
        self.assertEqual(git("config", "--get", "remote.origin.url", cwd=self.repo), str(self.remote))
        self.assertEqual(git("config", "--get", "user.name", cwd=self.repo), "Alchemy Autobuild")
        self.at_github()

    def test_config_is_cut_off_and_what_was_left_is_kept(self):
        self.ready()
        (self.dot / "config").write_text("[core]\n\tbare = false\n[remo")
        self.builds()
        said = self.righted()
        self.assertIn("config had lost its origin", said["found"])
        self.assertEqual((Path(said["kept"][0]) / "config").read_text(), "[core]\n\tbare = false\n[remo")
        self.at_github()

    def test_the_index_is_cut_off(self):
        self.ready()
        index = self.dot / "index"
        index.write_bytes(index.read_bytes()[:20])
        self.builds()
        self.assertIn("the index could not be read", self.righted()["found"][0])
        self.at_github()

    def test_object_files_with_nothing_in_them(self):
        self.ready()
        tip = git("rev-parse", "refs/remotes/origin/main", cwd=self.repo)
        tree = git("rev-parse", tip + "^{tree}", cwd=self.repo)
        loose = [self.dot / "objects" / x[:2] / x[2:] for x in (tip, tree)]
        for p in loose:
            self.assertTrue(p.is_file(), "the newest commit is not a loose object here: " + str(p))
            os.chmod(p, 0o644)
            p.write_bytes(b"")
        self.builds()
        said = self.righted()
        self.assertIn("2 object file(s) with nothing in them", said["found"])
        self.at_github()
        self.assertEqual(subprocess.run(["git", "-C", str(self.repo), "fsck", "--connectivity-only"],
                                        stdout=subprocess.PIPE, stderr=subprocess.PIPE).returncode, 0)

    def test_everything_at_once_and_found_at_the_start(self):
        self.ready()
        sid = self.submit("android", package("android"))
        (self.dot / "HEAD").write_bytes(b"")
        (self.dot / "config").write_bytes(b"")
        (self.dot / "refs/heads/main").write_bytes(b"")
        (self.dot / "refs/remotes/origin/autobuild-submit").mkdir(parents=True, exist_ok=True)
        (self.dot / "refs/remotes/origin/autobuild-submit" / sid).write_bytes(b"")
        r = self.runner()                                                  # the service comes up again after the crash
        said = self.righted()
        self.assertEqual(said["because"], "found at the start")
        self.assertEqual(len(said["found"]), 4)
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"android": "PASS"})
        self.assertEqual(self.log("error"), [])                            # no fetch ever failed
        self.at_github()

    def test_a_sound_checkout_is_left_alone(self):
        self.ready()
        before = (self.dot / "HEAD").read_bytes(), (self.dot / "config").read_bytes()
        self.assertIsNone(self.mod.mend(self.r.c))
        self.assertEqual(before, ((self.dot / "HEAD").read_bytes(), (self.dot / "config").read_bytes()))
        self.runner()
        self.builds()
        self.assertEqual(self.log("checkout-put-right"), [])
        self.assertFalse((self.root / "strays").exists())


class LastResort(Base):
    def spoil(self):
        """Damage that nothing above mends: the packed refs are not what git can read."""
        (self.dot / "packed-refs").write_bytes(b"\0\0\0 this is not a list of refs\n")
        fetch = subprocess.run(["git", "-C", str(self.repo), "fetch", "origin"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.assertNotEqual(fetch.returncode, 0)

    def test_trouble_that_lasts_ends_with_a_new_clone_and_the_old_one_is_kept(self):
        self.ready(reclone_after_minutes=0.02)
        self.spoil()
        self.submit("after", package("after"))
        out = self.r.poll_git(force=True)                                  # the trouble begins: nothing is done yet
        self.assertEqual([s for s, _ in out], ["git-sync"])
        self.assertEqual(self.log("checkout-made-new"), [])
        time.sleep(1.5)
        self.assertEqual(self.verdicts(self.r.poll_git(force=True)), {"after": "PASS"}, self.log())
        made = self.log("checkout-made-new")
        self.assertEqual(len(made), 1)
        aside = Path(made[0]["kept"])
        self.assertTrue(aside.name.startswith("repo.broken-") and (aside / ".git").is_dir())
        self.at_github()
        self.spoil()                                                       # again on the same day: not a second time
        self.submit("again", package("again"))
        self.r.poll_git(force=True)
        time.sleep(1.5)
        self.assertEqual([s for s, _ in self.r.poll_git(force=True)], ["git-sync"])
        self.assertEqual(len(self.log("checkout-made-new")), 1)
        self.assertIn("less than 24 hours ago", self.log("checkout-not-made-new")[0]["why"])
        self.assertEqual(len(list(self.root.glob("repo.broken-*"))), 1)

    def test_not_when_github_does_not_answer(self):
        self.ready(reclone_after_minutes=0.02)
        self.spoil()
        away = self.tmp / "remote-away.git"
        os.rename(self.remote, away)
        self.r.poll_git(force=True)
        time.sleep(1.5)
        self.r.poll_git(force=True)
        self.assertEqual(self.log("checkout-made-new"), [])
        self.assertEqual(list(self.root.glob("repo.broken-*")), [])
        os.rename(away, self.remote)
        self.r.poll_git(force=True)                                        # GitHub is back: the 30 minutes begin now
        self.assertEqual(self.log("checkout-made-new"), [])
        time.sleep(1.5)
        self.builds()
        self.assertEqual(len(self.log("checkout-made-new")), 1)

    def test_zero_means_never(self):
        self.ready(reclone_after_minutes=0)
        self.spoil()
        self.r.poll_git(force=True)
        time.sleep(1)
        self.r.poll_git(force=True)
        self.assertEqual(self.log("checkout-made-new"), [])
        self.assertTrue(self.log("error"))
        self.assertIn("exit", self.log("error")[0]["error"])               # with git's own words, as since v0.5.7

    def test_a_bad_setting_stops_the_start(self):
        for bad in (-1, "30", True):
            with self.assertRaises(ValueError, msg=str(bad)):
                self.runner(reclone_after_minutes=bad)


class Said(Base):
    def test_every_event_is_printed_as_it_is_logged(self):
        for n in ("a", "b"):
            self.submit(n, package(n))
        cp = subprocess.run([sys.executable, str(SCRIPT), "--config", str(self.config()), "--once"], text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=300)
        self.assertEqual(cp.returncode, 0, cp.stderr)
        lines = cp.stdout.splitlines()
        logged = self.log()
        for event in ("started", "start", "finish"):
            self.assertTrue([x for x in lines if f" {event} " in x], event)
        self.assertEqual(len([x for x in lines if " finish " in x and "status=PASS" in x]), 2)
        self.assertEqual(len([x for x in lines if x[2:3] == ":" and x.split()[1] in {e["event"] for e in logged}]), len(logged))
        self.assertIn("version=0.5.8", [x for x in lines if " started " in x][0])

    def test_what_was_cut_off_is_named_at_the_start(self):
        self.ready()
        sid = self.submit("cut", package("cut", script="sleep 300\n", timeout=600))
        self.mod._v3.sync_repo(self.r.c)
        sub = [s for s in self.mod._v3.git_pending_submissions(self.r.c) if s.name == sid][0]
        self.r._start(sub, 1, True, False)
        pid = self.r.running[sid]["proc"].pid
        self.wait(lambda: any(sid in x.get("submission_id", "") for x in self.slot_states()))
        os.killpg(pid, 9)                                                  # the machine goes down: nothing is tidied up
        self.r.running[sid]["proc"].wait()
        self.r.running.clear()
        self.runner()
        cut = self.log("found-interrupted")
        self.assertEqual([x["submission_ids"] for x in cut], [[sid]])
        self.runner()                                                      # it still has no outcome: said at every start until it has run
        self.assertEqual(len(self.log("found-interrupted")), 2)

    def slot_states(self):
        out = []
        for p in self.root.glob("slots/*/runner-state.json"):
            try:
                out.append(json.loads(p.read_text()))
            except ValueError:
                pass
        return out

    def wait(self, what, seconds=60):
        until = time.monotonic() + seconds
        while not what():
            self.assertLess(time.monotonic(), until, "it did not happen in time")
            time.sleep(0.05)


if __name__ == "__main__":
    unittest.main()
