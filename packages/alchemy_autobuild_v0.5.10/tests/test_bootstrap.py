"""Alchemy Autobuild v0.5.10 acceptance: the installer, and the drop-in that undid the v0.5.4 install.

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29; for v0.5.7 (Claude, Opus 5.6), v0.5.8 (Claude, Fable 5.2) and v0.5.10 (Claude, Sonnet 5.6) only the numbers were changed.

On 29 Dec 2026 bootstrap.sh of v0.5.4 wrote the unit and the service went on running v0.5.2: the drop-in
50-oorexx-runtime.conf sets ExecStart again, and a drop-in wins. These tests run the real bootstrap.sh
in a home folder of its own, with that drop-in as it was on the build host.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
BOOTSTRAP = HERE.parent / "bootstrap.sh"
ENTRY = str(HERE.parent / "alchemy_autobuild.py")
PACKAGES = Path(os.environ.get("ALCHEMY_REPO_ROOT") or HERE.parents[2]) / "packages"
AS_IT_WAS = ("[Service]\nExecStart=\nExecStart=/usr/bin/bash -c 'source /home/hc3/alchemy-autobuild/rexxenv.sh && exec "
             "/usr/bin/python3 /home/hc3/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.2/alchemy_autobuild.py "
             "--config /home/hc3/alchemy-autobuild/config.json'\n")
FAKE_SYSTEMCTL = """#!/bin/sh
case "$*" in
  *MainPID*) cat "$FAKE/pid" ;;
  *ExecStart*) cat "$FAKE/execstart" ;;
  *) echo "unexpected: $*" >&2; exit 9 ;;
esac
"""


class Bootstrap(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="ab0510-boot-"))
        self.home = self.tmp / "home"
        self.root = self.home / "alchemy-autobuild"
        (self.root / "repo/.git").mkdir(parents=True)
        (self.root / "repo/packages").mkdir()
        for v in ("0.3", "0.4", "0.4.1", "0.4.2", "0.5", "0.5.1", "0.5.2", "0.5.4", "0.5.6", "0.5.7", "0.5.8"):
            src = PACKAGES / ("alchemy_autobuild_v" + v)
            self.assertTrue(src.is_dir(), "dependency not in the repository: %s" % src)
            os.symlink(src, self.root / "repo/packages" / src.name)
        (self.root / "config.json").write_text(json.dumps({"root": str(self.root), "downloads": str(self.tmp / "dl"),
                                                           "repo_dir": str(self.root / "repo"), "repo_url": "x"}))
        self.unit = self.home / ".config/systemd/user/alchemy-autobuild.service"
        self.dropins = Path(str(self.unit) + ".d")
        self.dropins.mkdir(parents=True)
        self.unit.write_text("[Service]\nExecStart=/usr/bin/python3 old\n")
        self.fake = self.tmp / "fake"
        (self.fake / "bin").mkdir(parents=True)
        (self.fake / "bin/systemctl").write_text(FAKE_SYSTEMCTL)
        os.chmod(self.fake / "bin/systemctl", 0o755)
        self.sleeper = None

    def tearDown(self):
        if self.sleeper is not None:
            self.sleeper.kill()
            self.sleeper.wait()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def run_it(self, *args):
        env = dict(os.environ, HOME=str(self.home), FAKE=str(self.fake), PATH=str(self.fake / "bin") + ":" + os.environ["PATH"])
        env.pop("ALCHEMY_AUTOBUILD_ROOT", None)
        return subprocess.run(["sh", str(BOOTSTRAP), *args], env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)

    def test_the_drop_in_that_kept_v052_running_now_starts_this_version(self):
        conf = self.dropins / "50-oorexx-runtime.conf"
        conf.write_text(AS_IT_WAS)
        cp = self.run_it()
        self.assertEqual(cp.returncode, 0, cp.stdout + cp.stderr)
        now = conf.read_text()
        self.assertNotIn("alchemy_autobuild_v0.5.2", now)
        self.assertEqual(now, AS_IT_WAS.replace("/home/hc3/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.2/alchemy_autobuild.py", ENTRY))
        self.assertIn("source /home/hc3/alchemy-autobuild/rexxenv.sh && exec /usr/bin/python3 " + ENTRY, now)   # the ooRexx runtime stays
        kept = list(self.root.glob("50-oorexx-runtime.conf.before-v0.5.10.*"))
        self.assertEqual([k.read_text() for k in kept], [AS_IT_WAS])
        self.assertIn(ENTRY, self.unit.read_text())
        self.assertEqual((self.root / "alchemy-autobuild.service.before-v0.5.10").read_text(), "[Service]\nExecStart=/usr/bin/python3 old\n")
        self.assertIn("Changed drop-in", cp.stdout)
        self.assertIn("bootstrap.sh --check", cp.stdout)
        again = self.run_it()                                               # a second run changes nothing more
        self.assertEqual(again.returncode, 0, again.stderr)
        self.assertIn("already starts v0.5.10", again.stdout)
        self.assertEqual(conf.read_text(), now)
        self.assertEqual(len(list(self.root.glob("50-oorexx-runtime.conf.before-v0.5.10.*"))), 1)

    def test_a_drop_in_that_sets_no_command_is_left_alone(self):
        conf = self.dropins / "10-env.conf"
        conf.write_text("[Service]\nEnvironment=REXX_HOME=/opt/oorexx\n")
        cp = self.run_it()
        self.assertEqual(cp.returncode, 0, cp.stderr)
        self.assertEqual(conf.read_text(), "[Service]\nEnvironment=REXX_HOME=/opt/oorexx\n")
        self.assertEqual(list(self.root.glob("10-env.conf.before*")), [])

    def test_a_drop_in_command_it_does_not_understand_is_said_and_is_an_error(self):
        conf = self.dropins / "90-other.conf"
        conf.write_text("[Service]\nExecStart=\nExecStart=/usr/local/bin/start-autobuild\n")
        cp = self.run_it()
        self.assertEqual(cp.returncode, 3)
        self.assertIn("90-other.conf sets an ExecStart", cp.stderr)
        self.assertEqual(conf.read_text(), "[Service]\nExecStart=\nExecStart=/usr/local/bin/start-autobuild\n")

    def test_no_drop_ins_at_all_is_fine(self):
        shutil.rmtree(self.dropins)
        cp = self.run_it()
        self.assertEqual(cp.returncode, 0, cp.stderr)
        self.assertIn(ENTRY, self.unit.read_text())

    def check(self, execstart, running):
        self.sleeper = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)", running])
        (self.fake / "execstart").write_text("ExecStart={ path=/usr/bin/bash ; argv[]=/usr/bin/bash -c exec /usr/bin/python3 %s --config c ; }\n" % execstart)
        (self.fake / "pid").write_text("%d\n" % self.sleeper.pid)
        return self.run_it("--check")

    def test_check_passes_only_when_systemd_and_the_running_process_are_this_version(self):
        cp = self.check(ENTRY, ENTRY)
        self.assertEqual(cp.returncode, 0, cp.stdout + cp.stderr)
        self.assertIn("PASS: Autobuild v0.5.10 is installed and running", cp.stdout)

    def test_check_fails_as_on_29_dec_unit_written_but_v052_loaded_and_running(self):
        old = "/home/hc3/alchemy-autobuild/repo/packages/alchemy_autobuild_v0.5.2/alchemy_autobuild.py"
        cp = self.check(old, old)
        self.assertEqual(cp.returncode, 1)
        self.assertIn("FAIL: systemd will not start v0.5.10", cp.stdout)
        self.assertIn("FAIL: the running service is not v0.5.10", cp.stdout)
        self.assertNotIn("PASS", cp.stdout)

    def test_check_fails_when_reloaded_but_not_restarted(self):
        cp = self.check(ENTRY, "/somewhere/alchemy_autobuild_v0.5.4/alchemy_autobuild.py")
        self.assertEqual(cp.returncode, 1)
        self.assertNotIn("systemd will not start", cp.stdout)
        self.assertIn("FAIL: the running service is not v0.5.10", cp.stdout)


if __name__ == "__main__":
    unittest.main()
