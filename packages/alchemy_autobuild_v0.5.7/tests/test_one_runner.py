"""Alchemy Autobuild v0.5.7 acceptance: one runner for one root, and a checkout that puts itself right.

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-30.

Real runner, real processes, a real local Git remote; the harness is v0.5.6's. Point AUTOBUILD_UNDER_TEST at
v0.5.6's alchemy_autobuild.py to see what differs.
"""
import importlib.util
import json
import os
import signal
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
        self.repo, self.procs = self.root / "repo", []

    def tearDown(self):
        for p in self.procs:
            p.kill()
            p.wait()
        super().tearDown()

    def start(self, script, *more):
        """A runner as a process of its own, on this test's root; it is up when it has written its state."""
        state = self.root / "runner-state.json"
        state.unlink(missing_ok=True)
        p = subprocess.Popen([sys.executable, str(script), "--config", str(self.tmp / "config.json"), *more],
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.procs.append(p)
        self.wait(state.is_file)
        return p

    def wait(self, what, seconds=60):
        until = time.monotonic() + seconds
        while not what():
            self.assertLess(time.monotonic(), until, "it did not happen in time")
            time.sleep(0.05)

    def ready(self, **more):
        """A runner whose checkout exists and is up to date."""
        r = self.runner(**more)
        self.assertEqual(r.poll_git(force=True), [])
        return r

    def on_github(self, rel, text):
        """Somebody else's commit reaches main."""
        git("fetch", "-q", "origin", "main", cwd=self.seed)
        git("checkout", "-q", "--detach", "FETCH_HEAD", cwd=self.seed)
        (self.seed / rel).parent.mkdir(parents=True, exist_ok=True)
        (self.seed / rel).write_text(text)
        git("add", ".", cwd=self.seed)
        git("commit", "-q", "-m", "elsewhere: " + rel, cwd=self.seed)
        git("push", "-q", "origin", "HEAD:main", cwd=self.seed)

    def in_checkout(self, rel, text, commit=None):
        (self.repo / rel).parent.mkdir(parents=True, exist_ok=True)
        (self.repo / rel).write_text(text)
        if commit:
            git("add", rel, cwd=self.repo)
            git("commit", "-q", "-m", commit, cwd=self.repo)

    def builds(self, name="after"):
        sid = self.submit(name, package(name))
        self.assertEqual(self.verdicts(self.r.poll_git(force=True)), {name: "PASS"}, self.log("error"))
        self.assertIsNotNone(self.main_file(f"autobuild/receipts/{sid}.json"))

    def righted(self):
        x = self.log("checkout-put-right")
        self.assertEqual(len(x), 1, self.log())
        return x[0]

    def tags(self):
        return git("tag", "-l", "stray-*", cwd=self.repo).split()

    def at_github(self):
        self.assertEqual(git("rev-parse", "main", cwd=self.repo), git("rev-parse", "main", cwd=self.remote))
        self.assertEqual(git("symbolic-ref", "--short", "HEAD", cwd=self.repo), "main")
        self.assertEqual(git("status", "--porcelain", "-uno", cwd=self.repo), "")


class OneRunner(Base):
    def older(self, version):
        self.config()
        p = self.start(PACKAGES / f"alchemy_autobuild_v{version}/alchemy_autobuild.py")
        self.runner()
        time.sleep(1)
        self.submit("a", package("a", script=self.timed("a", 2)))
        t = time.monotonic() + 3
        while time.monotonic() < t:
            for sid, said in self.r.poll_git(force=True):                  # it never builds; it says who is there
                self.assertEqual(sid, "git-sync")
                self.assertIn(f"pid {p.pid}, alchemy_autobuild_v{version}", said)
        self.wait(lambda: len(self.results().get("a", [])) == 1)
        self.assertEqual(self.log("start"), [])
        p.send_signal(signal.SIGTERM)
        p.wait(20)
        self.builds()                                                      # the other one is gone: this one goes on by itself
        self.assertEqual({k: len(v) for k, v in self.results().items()}, {"a": 1, "after": 1})
        self.assertEqual(self.tags(), [])

    def test_a_v054_runner_at_work_on_this_root_as_on_29_dec(self):
        self.older("0.5.4")

    def test_a_v052_runner(self):
        self.older("0.5.2")

    def test_two_of_this_version_build_everything_once(self):
        self.config()
        p = self.start(SCRIPT)
        first_ns = json.loads((self.root / "runner-state.json").read_text())["started_ns"]
        q = subprocess.Popen(p.args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        self.procs.append(q)
        self.wait(lambda: self.log("error"))                               # the second one has seen the first
        self.assertEqual(json.loads((self.root / "runner-state.json").read_text())["started_ns"], first_ns)
        names = ["a", "b", "c", "d"]
        for n in names:
            self.submit(n, package(n, script=self.timed(n, 0.3)))
        self.wait(lambda: len(self.results()) == 4)
        time.sleep(1)
        self.assertEqual({k: len(v) for k, v in self.results().items()}, {n: 1 for n in names})
        self.assertTrue(any("another runner works on" in x["error"] for x in self.log("error")), self.log("error"))
        first = (self.root / "runner.lock").read_text()
        holder, other = (p, q) if f"pid {p.pid}," in first else (q, p)
        self.assertIn(f"pid {holder.pid}, v0.5.7", first)
        holder.kill()                                                      # killed, not stopped: the lock must not outlive it
        holder.wait()
        self.submit("e", package("e"))
        self.wait(lambda: "e" in self.results())
        self.assertIsNone(other.poll())

    def test_once_beside_another_says_so_and_is_not_a_success(self):
        self.config()
        p = self.start(SCRIPT)
        self.wait((self.root / "runner.lock").is_file)
        q = subprocess.run([sys.executable, str(SCRIPT), "--config", str(self.tmp / "config.json"), "--once"],
                           stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=60)
        self.assertEqual(q.returncode, 75, q.stderr)
        self.assertIn(f"pid {p.pid}, v0.5.7", q.stderr)

    def test_a_runner_on_another_root_is_no_hindrance(self):
        other = self.tmp / "other"
        other.mkdir()
        path = self.config()
        cfg = json.loads(path.read_text())
        cfg.update(root=str(other), repo_dir=str(other / "repo"), git_intake=False)
        (other / "config.json").write_text(json.dumps(cfg))
        self.procs.append(subprocess.Popen([sys.executable, str(PACKAGES / "alchemy_autobuild_v0.5.4/alchemy_autobuild.py"),
                                            "--config", str(other / "config.json")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL))
        self.wait((other / "runner-state.json").is_file)
        self.runner()
        self.builds()

    def test_list_pending_beside_a_runner_does_not_touch_its_checkout(self):
        self.config(git_poll_seconds=3600)
        self.submit("a", package("a", script=self.timed("a", 6)))
        self.start(SCRIPT)
        self.wait((self.marks / "a.begin").is_file)
        before = (self.repo / ".git/logs/HEAD").read_text(), (self.repo / ".git/FETCH_HEAD").stat().st_mtime_ns
        cp = subprocess.run([sys.executable, str(SCRIPT), "--config", str(self.tmp / "config.json"), "--list-pending"],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, timeout=60)
        self.assertEqual(cp.returncode, 0, cp.stderr)
        self.assertEqual([self.name(x) for x in cp.stdout.split()], ["a"])
        self.assertEqual(before, ((self.repo / ".git/logs/HEAD").read_text(), (self.repo / ".git/FETCH_HEAD").stat().st_mtime_ns))


class PutRight(Base):
    def test_commits_that_never_reached_github_as_on_29_dec(self):
        self.ready()
        self.in_checkout("autobuild/results/x/result.json", "{}\n", "autobuild: 20261229T221850Z-6ef8b9c6cf0a-d0969a3b")
        self.in_checkout("autobuild/receipts/x.json", "{}\n", "autobuild: reject branch submission x")
        lost = git("rev-parse", "HEAD", cwd=self.repo)
        self.on_github("autobuild/receipts/x.json", '{"status": "PASS"}\n')
        self.builds()
        said = self.righted()
        self.assertIn("2 commit(s) that never reached GitHub", said["found"][0])
        self.assertIn("reject branch submission x", said["found"][0])
        self.assertIn("fast-forward", said["because"])                     # git's own words
        self.assertEqual([git("rev-parse", t, cwd=self.repo) for t in self.tags()], [lost])
        self.assertEqual(self.main_file("autobuild/receipts/x.json"), '{"status": "PASS"}')
        self.at_github()

    def test_another_branch_and_an_edited_file_as_on_10_nov(self):
        self.ready()
        git("checkout", "-q", "-b", "slam450", cwd=self.repo)
        self.in_checkout("work.txt", "work\n", "somebody's work")
        self.on_github("README.md", "new\n")
        self.in_checkout("README.md", "edited here\n")
        self.builds()
        said = self.righted()
        self.assertIn("README.md", said["found"][0])
        self.assertIn("at slam450, not at main", said["found"][1])
        self.assertEqual(git("show", self.tags()[0] + ":README.md", cwd=self.repo), "edited here")
        self.assertEqual(git("show", "slam450:work.txt", cwd=self.repo), "work")
        self.at_github()

    def test_a_rebase_that_stopped_at_a_conflict(self):
        self.ready()
        self.in_checkout("README.md", "ours\n", "autobuild: ours")
        lost = git("rev-parse", "HEAD", cwd=self.repo)
        self.on_github("README.md", "theirs\n")
        self.assertNotEqual(subprocess.run(["git", "-C", str(self.repo), "pull", "-q", "--rebase", "origin", "main"],
                                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode, 0)
        self.builds()
        self.assertIn("a rebase that was not finished", self.righted()["found"])
        self.assertIn(lost, [git("rev-parse", t, cwd=self.repo) for t in self.tags()])
        self.assertEqual(self.main_file("README.md"), "theirs")
        self.at_github()

    def test_commits_without_a_branch_are_kept(self):
        self.ready()
        git("checkout", "-q", "--detach", cwd=self.repo)
        self.in_checkout("README.md", "detached\n", "on no branch")
        lost = git("rev-parse", "HEAD", cwd=self.repo)
        self.in_checkout("README.md", "and an edit\n")
        self.on_github("README.md", "new\n")
        self.builds()
        self.assertTrue(any(subprocess.run(["git", "-C", str(self.repo), "merge-base", "--is-ancestor", lost, t]).returncode == 0 for t in self.tags()))
        self.at_github()

    def test_a_file_in_the_way_is_moved_not_lost(self):
        self.ready()
        self.in_checkout("packages/ü new/file.txt", "left here\n")
        self.on_github("packages/ü new/file.txt", "from GitHub\n")
        self.builds()
        kept = Path(self.righted()["kept"][0])
        self.assertEqual((kept / "packages/ü new/file.txt").read_text(), "left here\n")
        self.assertEqual((self.repo / "packages/ü new/file.txt").read_text(), "from GitHub\n")
        self.at_github()

    def test_an_old_lock_goes_a_fresh_one_is_somebody_at_work(self):
        self.ready()
        self.on_github("new.txt", "new\n")
        lock = self.repo / ".git/index.lock"
        lock.write_text("")
        out = self.r.poll_git(force=True)
        self.assertIn("index.lock", out[0][1])
        self.assertTrue(lock.exists())
        self.assertEqual(self.log("checkout-put-right"), [])
        os.utime(lock, (time.time() - 3600,) * 2)
        self.builds()
        self.assertIn("index.lock, 60 minutes old", self.righted()["found"][0])
        self.at_github()

    def test_github_out_of_reach_changes_nothing_and_is_said_once(self):
        r = self.ready()
        self.in_checkout("mine.txt", "x\n", "autobuild: not pushed yet")
        head = git("rev-parse", "HEAD", cwd=self.repo)
        away = self.tmp / "away.git"
        self.remote.rename(away)
        for _ in range(5):
            self.assertIn("does not appear to be a git repository", r.poll_git(force=True)[0][1])
        self.assertEqual(len(self.log("error")), 1)
        self.assertEqual((git("rev-parse", "HEAD", cwd=self.repo), self.tags()), (head, []))
        away.rename(self.remote)
        self.builds()                                                      # what was only waiting to be pushed goes with it
        self.assertEqual(self.log("checkout-put-right"), [])
        self.assertEqual(self.main_file("mine.txt"), "x")
        self.assertEqual(self.log("sent-later")[0]["commits"], ["autobuild: not pushed yet"])
        self.at_github()

    def test_somebodys_own_commit_on_this_main_is_kept_and_never_published(self):
        self.ready()
        self.in_checkout("secret-plan.txt", "x\n", "work in the wrong place")
        lost = git("rev-parse", "HEAD", cwd=self.repo)
        self.builds()
        self.assertIsNone(self.main_file("secret-plan.txt"))
        self.assertEqual([git("rev-parse", t, cwd=self.repo) for t in self.tags()], [lost])
        self.assertIn("did not make", self.righted()["because"])
        self.at_github()


if __name__ == "__main__":
    unittest.main()
