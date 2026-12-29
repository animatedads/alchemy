"""Alchemy Autobuild v0.5.4 acceptance: the order of the queue, and nothing left running.

Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.

Each test drives the real runner against a real local Git remote. Point
AUTOBUILD_UNDER_TEST at v0.5.2's alchemy_autobuild.py to see what differs.
"""
import importlib.util
import json
import os
import shutil
import subprocess
import tempfile
import time
import unittest
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPT = Path(os.environ.get("AUTOBUILD_UNDER_TEST") or (HERE.parent / "alchemy_autobuild.py"))
DAEMON = "import os,sys,time\nif os.fork(): os._exit(0)\nos.setsid()\nopen(sys.argv[2],'w').write(str(os.getpid()))\ntime.sleep(120)\n"


def git(*args, cwd=None):
    return subprocess.run(["git", *args], cwd=cwd, check=True, text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout.strip()


def package(name, kind="oorexx", script="echo ran\n", timeout=30, files=None, test=None, env=None):
    folder = "spheres" if kind == "sphere" else "packages"
    t = {"name": "own", "argv": ["sh", "tests/run.sh"], "timeout_seconds": timeout}
    t.update(test or {})
    m = {"schema": "alchemy.autobuild.integration/0.3", "package": {"name": name, "version": "0.1", "kind": kind},
         "tests": [t], "publish": {"tree": {"source": ".", "path": f"{folder}/{name}_v0.1"}}}
    if env:
        m["environment"] = env
    out = {"integration.json": json.dumps(m), "tests/run.sh": script, "README.md": "Describes packages/something_v1.\n"}
    out.update(files or {})
    return out


def load():
    spec = importlib.util.spec_from_file_location("autobuild_under_test_%d" % time.time_ns(), SCRIPT)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def alive(pid):
    try:
        return Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[0] != "Z"
    except OSError:
        return False


class Queue(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="ab054-"))
        self.remote = self.tmp / "remote.git"
        git("init", "--bare", "-b", "main", str(self.remote))
        self.seed = self.tmp / "seed"
        git("clone", "-q", str(self.remote), str(self.seed))
        git("config", "user.email", "seed@test", cwd=self.seed)
        git("config", "user.name", "seed", cwd=self.seed)
        (self.seed / "README.md").write_text("seed\n")
        git("add", ".", cwd=self.seed)
        git("commit", "-q", "-m", "seed", cwd=self.seed)
        git("push", "-q", "origin", "HEAD:main", cwd=self.seed)
        self.base = git("rev-parse", "HEAD", cwd=self.seed)
        self.root, self.downloads = self.tmp / "root", self.tmp / "Downloads"
        self.downloads.mkdir()
        self.n = 0

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def runner(self, **more):
        cfg = {"root": str(self.root), "downloads": str(self.downloads), "repo_dir": str(self.root / "repo"),
               "repo_url": str(self.remote), "branch": "main", "poll_seconds": 0.1, "git_poll_seconds": 0.1}
        cfg.update(more)
        path = self.tmp / "config.json"
        path.write_text(json.dumps(cfg))
        self.mod = load()
        return self.mod.Runner(self.mod.load_config(str(path)), start_ns=time.time_ns())

    def submit(self, name, files):
        self.n += 1
        sid = "20260101T0000%02dZ-T-%s-v0.1-000000" % (self.n, name)
        git("checkout", "-q", "--detach", self.base, cwd=self.seed)
        d = self.seed / "autobuild/inbox" / sid
        for rel, data in files.items():
            p = d / "package" / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(data)
        (d / "ready.json").write_text(json.dumps({"schema": "alchemy.autobuild.git-submission/0.1", "submission_id": sid,
                                                  "package_path": "package", "submitted_by": "T"}))
        git("add", ".", cwd=self.seed)
        git("commit", "-q", "-m", sid, cwd=self.seed)
        git("push", "-q", "origin", "HEAD:refs/heads/autobuild-submit/" + sid, cwd=self.seed)
        return sid

    def names(self, out):
        return [x[0].split("-")[2] if "-T-" in x[0] else x[0] for x in out]

    def result(self, name):
        for f in (self.root / "repo/autobuild/results").glob("*/result.json"):
            d = json.loads(f.read_text())
            if d.get("package", {}).get("name") == name:
                return d
        self.fail("no result for " + name)

    # --- order

    def test_spheres_go_first_whatever_kind_they_call_themselves(self):
        self.submit("slow", package("slow"))
        self.submit("alone", package("alone", "sphere"))
        self.submit("later", package("later"))
        other = package("other", "sphere", files={"tests/word.rex": "/* names packages/x and REPO_ROOT, needs neither */\n"})
        other["integration.json"] = other["integration.json"].replace('"kind": "sphere"', '"kind": "oorexx"')
        self.submit("other", other)
        out = self.runner().poll_git(force=True)
        self.assertEqual(self.names(out), ["alone", "other", "slow", "later"])
        self.assertEqual({s for _, s in out}, {"PASS"})

    def test_a_sphere_that_needs_a_waiting_package_gets_its_turn_after_it(self):
        need = 'echo x >> %s\ntest -f "$ALCHEMY_REPO_ROOT/packages/base_v0.1/README.md"\n' % (self.tmp / "runs")
        self.submit("base", package("base"))
        self.submit("direct", package("direct", "sphere", need))
        self.submit("path", package("path", "sphere", env={"set": {"X": "${REPO_ROOT}/packages/base_v0.1"}, "require_dirs": ["X"]}))
        self.submit("last", package("last"))
        self.submit("alone", package("alone", "sphere"))
        out = self.runner().poll_git(force=True)
        self.assertEqual(self.names(out), ["alone", "base", "direct", "path", "last"])
        self.assertEqual({s for _, s in out}, {"PASS"})
        self.assertEqual((self.tmp / "runs").read_text(), "x\nx\n")          # tried once before its turn, once in it
        self.assertEqual(len(list((self.root / "repo/autobuild/results").glob("*/result.json"))), 5)
        self.assertEqual(git("status", "--porcelain", cwd=self.root / "repo"), "")
        self.assertEqual(list((self.root / "staging").iterdir()), [])

    def test_a_sphere_that_is_wrong_fails_in_its_turn_and_once(self):
        self.submit("slow", package("slow"))
        self.submit("wrong", package("wrong", "sphere", "exit 4\n"))
        r = self.runner()
        out = r.poll_git(force=True)
        self.assertEqual([(n, s) for n, (_, s) in zip(self.names(out), out)], [("slow", "PASS"), ("wrong", "FAIL")])
        self.assertEqual(self.result("wrong")["tests"][0]["returncode"], 4)
        self.assertEqual(r.poll_git(force=True), [])

    def test_spheres_first_can_be_switched_off(self):
        self.submit("slow", package("slow"))
        self.submit("alone", package("alone", "sphere"))
        self.assertEqual(self.names(self.runner(spheres_first=False).poll_git(force=True)), ["slow", "alone"])

    def test_what_arrives_meanwhile_is_seen_before_the_next(self):
        self.submit("one", package("one"))
        self.submit("two", package("two"))
        r = self.runner()
        engine, real, sent = self.mod._v3, self.mod._v3.integrate_git_submission, []

        def integrate(c, sub, ns):
            if not sent:
                sent.append(self.submit("alone", package("alone", "sphere")))
                with zipfile.ZipFile(self.tmp / "z.tmp", "w") as z:
                    for rel, data in package("fromzip").items():
                        z.writestr("fromzip/" + rel, data)
                os.replace(self.tmp / "z.tmp", self.downloads / "fromzip.zip")
            return real(c, sub, ns)
        engine.integrate_git_submission = integrate
        self.assertEqual(self.names(r.poll_git(force=True)), ["one", "alone", "two"])
        self.assertEqual(self.result("fromzip")["status"], "PASS")          # and the ZIP did not wait for the end

    def test_each_one_once_also_when_it_fails(self):
        self.submit("bad", package("bad", script="exit 3\n"))
        self.submit("good", package("good"))
        r = self.runner()
        self.assertEqual([s for _, s in r.poll_git(force=True)], ["FAIL", "PASS"])
        self.assertEqual(r.poll_git(force=True), [])

    def test_the_list_is_the_one_v05_reads(self):
        for i in range(4):
            self.submit("p%d" % i, package("p%d" % i))
        r = self.runner()
        r.poll_git(force=True)
        self.submit("new", package("new"))
        git("push", "-q", "origin", "HEAD:refs/heads/some/other-branch", cwd=self.seed)
        repo = self.root / "repo"
        self.assertEqual(self.names([(s.name,) for s in self.mod.pending_submissions(repo)]), ["new"])
        self.assertEqual(self.mod.pending_submissions(repo), self.mod._inbox.pending_submissions(repo))

    def test_the_state_says_what_waits(self):
        self.submit("one", package("one", script='cat "$ALCHEMY_AUTOBUILD_ROOT/runner-state.json"\n'))
        self.submit("two", package("two"))
        self.runner().poll_git(force=True)
        d = self.result("one")
        said = json.loads((self.root / "repo" / d["tests"][0]["stdout_path"]).read_text())
        self.assertEqual((said["status"], said["waiting_behind_it"]), ("git-running", 1))
        self.assertIn("since", said)

    # --- what a test leaves behind

    def leaver(self, name, tail="", **kw):
        pid = self.tmp / (name + ".pid")
        script = f"python3 tests/left.py secret-word {pid}\nwhile [ ! -s {pid} ]; do sleep 0.05; done\necho done\n" + tail
        self.submit(name, package(name, script=script, files={"tests/left.py": DAEMON}, **kw))
        return pid

    def test_a_process_left_behind_is_ended_and_named(self):
        pid = self.leaver("leaver")                                         # it holds stdout open, in a session of its own
        t = time.monotonic()
        self.assertEqual([s for _, s in self.runner().poll_git(force=True)], ["PASS"])
        self.assertLess(time.monotonic() - t, 20)
        self.assertFalse(alive(pid.read_text()))
        d = self.result("leaver")
        self.assertEqual(len(d["tests"][0]["left_running"]), 1)
        self.assertIn("left.py", d["tests"][0]["left_running"][0])
        self.assertNotIn("secret-word", json.dumps(d["tests"][0]["left_running"]))

    def test_a_timeout_ends_everything_and_returns(self):
        pid = self.leaver("stuck", "sleep 100\n", timeout=2)
        t = time.monotonic()
        self.assertEqual([s for _, s in self.runner().poll_git(force=True)], ["FAIL"])
        self.assertLess(time.monotonic() - t, 20)
        self.assertFalse(alive(pid.read_text()))
        d = self.result("stuck")["tests"][0]
        self.assertTrue(d["timed_out"])
        self.assertIn("done", (self.root / "repo" / d["stdout_path"]).read_text())

    def test_leftovers_can_be_left(self):
        pid = self.leaver("kept")
        self.assertEqual([s for _, s in self.runner(end_leftovers=False).poll_git(force=True)], ["PASS"])
        self.assertTrue(alive(pid.read_text()))
        os.kill(int(pid.read_text()), 9)
        self.assertEqual(len(self.result("kept")["tests"][0]["left_running"]), 1)

    def test_nobody_elses_process_is_touched(self):
        other = subprocess.Popen(["sleep", "60"])
        try:
            self.leaver("leaver")
            self.runner().poll_git(force=True)
            self.assertIsNone(other.poll())
        finally:
            other.kill()
            other.wait()

    def test_output_that_is_no_utf8_and_the_environment_of_v04(self):
        self.submit("odd", package("odd", script="printf 'a\\377b\\n'; test \"$WORD\" = yes\n", test={"environment": {"set": {"WORD": "yes"}, "report": ["WORD"]}}))
        self.assertEqual([s for _, s in self.runner().poll_git(force=True)], ["PASS"])
        t = self.result("odd")["tests"][0]
        self.assertEqual(t["environment"]["WORD"], "yes")
        self.assertNotIn("left_running", t)

    def test_a_bad_setting_stops_the_start(self):
        with self.assertRaises(ValueError):
            self.runner(spheres_first="yes")


if __name__ == "__main__":
    unittest.main()
