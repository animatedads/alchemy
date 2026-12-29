"""Alchemy Autobuild v0.5.6 acceptance: three at once, each in rooms of its own.

Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29.

Each test drives the real runner, with real slot processes, against a real
local Git remote. Nothing is mocked. Point AUTOBUILD_UNDER_TEST at v0.5.4's
alchemy_autobuild.py to see what differs.
"""
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import unittest
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCRIPT = Path(os.environ.get("AUTOBUILD_UNDER_TEST") or (HERE.parent / "alchemy_autobuild.py"))
TOOL = HERE.parent / "tools" / "alchemy_submit.py"


def git(*args, cwd=None):
    return subprocess.run(["git", *args], cwd=cwd, check=True, text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE).stdout.strip()


def package(name, kind="oorexx", script="echo ran\n", timeout=60, files=None, parallel=None, version="0.1"):
    folder = "spheres" if kind == "sphere" else "packages"
    m = {"schema": "alchemy.autobuild.integration/0.3", "package": {"name": name, "version": version, "kind": kind},
         "tests": [{"name": "own", "argv": ["sh", "tests/run.sh"], "timeout_seconds": timeout}],
         "publish": {"tree": {"source": ".", "path": f"{folder}/{name}_v{version}"}}}
    if parallel:
        m["parallel"] = parallel
    out = {"integration.json": json.dumps(m), "tests/run.sh": script, "README.md": "A package.\n"}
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


class Case(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp(prefix="ab055-"))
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
        self.marks = self.root / "marks"           # where test scripts say when they ran; /tmp itself is the slot's own
        self.marks.mkdir(parents=True)
        self.n = 0
        self.r = None

    def tearDown(self):
        if self.r is not None and getattr(self.r, "running", None):
            self.r.stop_slots()
        shutil.rmtree(self.tmp, ignore_errors=True)

    def config(self, **more):
        cfg = {"root": str(self.root), "downloads": str(self.downloads), "repo_dir": str(self.root / "repo"),
               "repo_url": str(self.remote), "branch": "main", "poll_seconds": 0.1, "git_poll_seconds": 0.1}
        cfg.update(more)
        path = self.tmp / "config.json"
        path.write_text(json.dumps(cfg))
        return path

    def runner(self, **more):
        path = self.config(**more)
        self.mod = load()
        self.r = self.mod.Runner(self.mod.load_config(str(path)), start_ns=time.time_ns())
        return self.r

    def submit(self, name, files, by="T"):
        self.n += 1
        sid = "20260101T0000%02dZ-%s-%s-v0.1-000000" % (self.n, by, name)
        git("checkout", "-q", "--detach", self.base, cwd=self.seed)
        d = self.seed / "autobuild/inbox" / sid
        for rel, data in files.items():
            p = d / "package" / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(data)
        (d / "ready.json").write_text(json.dumps({"schema": "alchemy.autobuild.git-submission/0.1", "submission_id": sid,
                                                  "package_path": "package", "submitted_by": by}))
        git("add", ".", cwd=self.seed)
        git("commit", "-q", "-m", sid, cwd=self.seed)
        git("push", "-q", "origin", "HEAD:refs/heads/autobuild-submit/" + sid, cwd=self.seed)
        return sid

    def timed(self, name, seconds=1.5, more=""):
        """A test script that says when it began and ended."""
        return (f"date +%s.%N > {self.marks}/{name}.begin\n{more}sleep {seconds}\n"
                f"date +%s.%N > {self.marks}/{name}.end\n")

    def span(self, name):
        return (float((self.marks / (name + ".begin")).read_text()), float((self.marks / (name + ".end")).read_text()))

    def together(self, a, b):
        (a0, a1), (b0, b1) = self.span(a), self.span(b)
        return a0 < b1 and b0 < a1

    def most_at_once(self, names):
        points = []
        for n in names:
            b, e = self.span(n)
            points += [(b, 1), (e, -1)]
        now = top = 0
        for _, step in sorted(points):
            now += step
            top = max(top, now)
        return top

    def name(self, sid):
        return sid.split("-")[2]

    def verdicts(self, out):
        return {self.name(sid): status for sid, status in out}

    def main_file(self, rel):
        """A file as it is on the remote's main."""
        try:
            return git("show", "main:" + rel, cwd=self.remote)
        except subprocess.CalledProcessError:
            return None

    def results(self):
        git("fetch", "-q", "origin", "main", cwd=self.seed)
        names = git("ls-tree", "-r", "--name-only", "FETCH_HEAD", "autobuild/results", cwd=self.seed).splitlines()
        out = {}
        for rel in names:
            if rel.endswith("/result.json"):
                d = json.loads(git("show", "FETCH_HEAD:" + rel, cwd=self.seed))
                out.setdefault(d.get("package", {}).get("name"), []).append(d)
        return out

    def log(self, event=None):
        p = self.root / "queue.log"
        lines = [json.loads(x) for x in p.read_text().splitlines()] if p.is_file() else []
        return [x for x in lines if event is None or x["event"] == event]


class Slots(Case):
    def test_three_run_at_the_same_time_and_not_four(self):
        names = ["a", "b", "c", "d"]
        for n in names:
            self.submit(n, package(n, script=self.timed(n)))
        out = self.runner().poll_git(force=True)
        self.assertEqual(self.verdicts(out), {n: "PASS" for n in names})
        self.assertEqual(self.most_at_once(names), 3)
        for n in names:                                                     # every one is published, with its receipt
            self.assertEqual(self.main_file(f"packages/{n}_v0.1/README.md"), "A package.")
        self.assertEqual(len(self.results()), 4)
        self.assertEqual(git("status", "--porcelain", cwd=self.root / "repo"), "")
        self.assertEqual(self.r.poll_git(force=True), [])                   # and none of them runs again

    def test_the_number_of_slots_is_a_setting(self):
        for n in ("a", "b", "c"):
            self.submit(n, package(n, script=self.timed(n, 1)))
        self.runner(parallel=2).poll_git(force=True)
        self.assertEqual(self.most_at_once(["a", "b", "c"]), 2)

    def test_each_has_its_own_checkout_and_its_own_autobuild_root(self):
        say = 'echo "$ALCHEMY_REPO_ROOT" > %s/$NAME.repo\necho "$ALCHEMY_AUTOBUILD_ROOT" > %s/$NAME.root\n' % (self.marks, self.marks)
        for n in ("a", "b", "c"):
            self.submit(n, package(n, script=self.timed(n, 1.5, say.replace("$NAME", n) + 'echo dirt > "$ALCHEMY_REPO_ROOT/left-by-%s"\n' % n)))
        self.assertEqual(set(self.verdicts(self.runner().poll_git(force=True)).values()), {"PASS"})
        repos = {(self.marks / f"{n}.repo").read_text().strip() for n in ("a", "b", "c")}
        self.assertEqual(len(repos), 3)
        self.assertNotIn(str(self.root / "repo"), repos)                    # the service's own checkout is not a workplace
        for repo in repos:
            self.assertTrue(repo.startswith(str(self.root / "slots")))
        self.assertEqual(git("status", "--porcelain", cwd=self.root / "repo"), "")
        self.assertIsNone(self.main_file("left-by-a"))                      # what a test drops in the checkout is not published

    def test_what_one_build_leaves_in_its_checkout_the_next_does_not_see(self):
        self.submit("dirty", package("dirty", script='echo x > "$ALCHEMY_REPO_ROOT/left-behind"\necho y >> "$ALCHEMY_REPO_ROOT/README.md"\n'))
        r = self.runner(parallel=2)
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"dirty": "PASS"})
        look = 'test ! -e "$ALCHEMY_REPO_ROOT/left-behind"\ntest "$(cat "$ALCHEMY_REPO_ROOT/README.md")" = seed\n'
        self.submit("next", package("next", script=look))
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"next": "PASS"})
        self.assertEqual(self.log("not-yet"), [])                           # it passed in the slot, in the same checkout
        swept = self.log("slot-swept")
        self.assertEqual(len(swept), 1)
        self.assertIn("left-behind", " ".join(swept[0]["left_in_checkout"]))

    def test_rooms_same_port_same_tmp_file_at_the_same_time(self):
        r = self.runner()
        self.assertTrue(r.rooms, "this machine cannot build the rooms: " + r.rooms_why)
        port = ("python3 -c \"import socket,time; s=socket.socket(); s.bind(('127.0.0.1',7331)); s.listen(); time.sleep(1.5)\"\n")
        fixed = Path("/tmp/ab055-fixed-name-%d.txt" % os.getpid())
        fixed.unlink(missing_ok=True)
        for n in ("a", "b", "c"):
            body = (f"echo {n} > {fixed}\n" + port
                    + f'test "$(cat {fixed})" = {n}\ntest "$(grep -c : /proc/net/dev)" = 1\n')
            self.submit(n, package(n, script=self.timed(n, 0, body)))
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {n: "PASS" for n in "abc"})
        self.assertEqual(self.most_at_once(["a", "b", "c"]), 3)
        self.assertEqual(self.log("not-yet"), [])                           # they passed side by side, not on a second try
        self.assertFalse(fixed.exists())                                    # the machine's own /tmp never saw it
        self.assertIn("network", self.results()["a"][0]["tests"][0]["rooms"])
        self.assertEqual(self.results()["a"][0]["tests"][0]["argv"], ["sh", "tests/run.sh"])

    def test_a_package_can_ask_for_the_real_network(self):
        r = self.runner()
        self.assertTrue(r.rooms, "this machine cannot build the rooms: " + r.rooms_why)
        here = len([x for x in Path("/proc/net/dev").read_text().splitlines() if ":" in x])
        self.submit("net", package("net", script='test "$(grep -c : /proc/net/dev)" = %d\n' % here, parallel={"network": True}))
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"net": "PASS"})
        self.assertEqual(self.log("not-yet"), [])
        self.assertNotIn("network", self.results()["net"][0]["tests"][0]["rooms"])

    def test_rooms_can_be_switched_off(self):
        left = Path("/tmp/ab055-plain-%d" % os.getpid())
        self.addCleanup(left.unlink, missing_ok=True)
        self.submit("plain", package("plain", script='echo x > %s\ncase "$TMPDIR" in */slots/1/tmp) ;; *) exit 5;; esac\n' % left))
        r = self.runner(sandbox="off")
        self.assertFalse(r.rooms)
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"plain": "PASS"})
        self.assertNotIn("rooms", self.results()["plain"][0]["tests"][0])
        self.assertTrue(left.exists())                                      # /tmp was the machine's; TMPDIR was the slot's
        self.assertEqual(self.r.poll_git(force=True), [])


class Verdicts(Case):
    def test_a_fail_in_a_slot_is_not_final_it_runs_again_alone(self):
        only_alone = 'echo x >> %s/runs\ncase "$ALCHEMY_AUTOBUILD_ROOT" in */slots/*) exit 9;; esac\n' % self.marks
        self.submit("shy", package("shy", script=only_alone))
        self.submit("fine", package("fine"))
        out = self.runner().poll_git(force=True)
        self.assertEqual(self.verdicts(out), {"shy": "PASS", "fine": "PASS"})
        self.assertEqual((self.marks / "runs").read_text(), "x\nx\n")       # once in a slot, once alone
        self.assertEqual(len(self.results()["shy"]), 1)                     # the slot's try left no result and no receipt
        self.assertEqual([x["submission_id"].split("-")[2] for x in self.log("not-yet")], ["shy"])
        alone = [x for x in self.log("start") if x.get("alone")]
        self.assertEqual(len(alone), 1)
        self.assertIn("failed in a slot", alone[0]["alone"])

    def test_one_that_is_wrong_fails_once_and_with_its_own_exit_code(self):
        self.submit("bad", package("bad", script="echo x >> %s/runs\nexit 3\n" % self.marks))
        self.submit("good", package("good"))
        r = self.runner()
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"bad": "FAIL", "good": "PASS"})
        d = self.results()["bad"]
        self.assertEqual(len(d), 1)
        self.assertEqual(d[0]["tests"][0]["returncode"], 3)
        self.assertNotIn("rooms", d[0]["tests"][0])                         # the run that counts had the machine as it is
        self.assertIsNone(self.main_file("packages/bad_v0.1/README.md"))
        self.assertEqual(r.poll_git(force=True), [])

    def test_while_one_waits_to_run_alone_nothing_else_is_running(self):
        self.submit("bad", package("bad", script=("case \"$ALCHEMY_AUTOBUILD_ROOT\" in */slots/*) exit 9;; esac\n" + self.timed("bad", 1))))
        for n in ("a", "b", "c", "d"):
            self.submit(n, package(n, script=self.timed(n, 1)))
        out = self.runner().poll_git(force=True)
        self.assertEqual(set(self.verdicts(out).values()), {"PASS"})
        for n in ("a", "b", "c", "d"):
            self.assertFalse(self.together("bad", n), n)

    def test_in_turn_repeats_it_in_a_slot_and_off_takes_the_slots_word(self):
        script = "echo x >> %s/runs\nexit 3\n" % self.marks
        self.submit("bad", package("bad", script=script))
        self.assertEqual(self.verdicts(self.runner(confirm_failures="off").poll_git(force=True)), {"bad": "FAIL"})
        self.assertEqual((self.marks / "runs").read_text(), "x\n")
        self.assertIn("rooms", self.results()["bad"][0]["tests"][0])
        self.submit("slow", package("slow", script=self.timed("slow", 1)))
        self.submit("bad2", package("bad2", script=script))
        r = self.runner(confirm_failures="in-turn")
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"slow": "PASS", "bad2": "FAIL"})
        self.assertEqual((self.marks / "runs").read_text(), "x\nx\nx\n")    # bad once; bad2 beside slow, then in its turn
        self.assertEqual([x for x in self.log("start") if x.get("alone")], [])

    def test_a_package_can_ask_to_run_alone(self):
        self.submit("alone", package("alone", script=self.timed("alone", 1), parallel={"exclusive": True}))
        for n in ("a", "b"):
            self.submit(n, package(n, script=self.timed(n, 1)))
        out = self.runner().poll_git(force=True)
        self.assertEqual(set(self.verdicts(out).values()), {"PASS"})
        self.assertFalse(self.together("alone", "a") or self.together("alone", "b"))
        self.assertTrue(self.together("a", "b"))

    def test_a_zip_from_downloads_still_runs_and_runs_alone(self):
        for n in ("a", "b"):
            self.submit(n, package(n, script=self.timed(n, 1)))
        r = self.runner()
        with zipfile.ZipFile(self.tmp / "z.tmp", "w") as z:
            for rel, data in package("fromzip", script=self.timed("fromzip", 1)).items():
                z.writestr("fromzip/" + rel, data)
        os.replace(self.tmp / "z.tmp", self.downloads / "fromzip.zip")
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"a": "PASS", "b": "PASS"})
        self.assertEqual(self.results()["fromzip"][0]["status"], "PASS")
        self.assertFalse(self.together("fromzip", "a") or self.together("fromzip", "b"))


class Waiting(Case):
    def test_one_that_mentions_an_older_waiting_one_is_held_until_it_is_published(self):
        need = 'echo x >> %s/runs\ntest -f "$ALCHEMY_REPO_ROOT/packages/base_v0.1/README.md"\n' % self.marks
        self.submit("base", package("base", script=self.timed("base", 1.5)))
        self.submit("user", package("user", script=need + self.timed("user", 0), files={"src/Use.cls": "::requires 'packages/base_v0.1/Base.cls'\n"}))
        self.submit("other", package("other", script=self.timed("other", 1.5)))
        out = self.runner().poll_git(force=True)
        self.assertEqual(self.verdicts(out), {"base": "PASS", "user": "PASS", "other": "PASS"})
        self.assertEqual((self.marks / "runs").read_text(), "x\n")          # once: it did not have to fail first
        self.assertEqual(self.log("not-yet"), [])
        self.assertGreater(self.span("user")[0], self.span("base")[1])
        self.assertTrue(self.together("base", "other"))                     # what does not wait runs beside it

    def test_a_longer_name_is_not_a_mention(self):
        self.submit("base", package("base", script=self.timed("base", 1.5)))
        text = "Not base_v0.12, not base_v0.1.3, not base_v0.1-dev2, not xbase_v0.1.\n"
        self.submit("near", package("near", script=self.timed("near", 1.5), files={"NOTES.md": text}))
        self.runner().poll_git(force=True)
        self.assertTrue(self.together("base", "near"))
        m = self.mod._whole_word
        self.assertTrue(m("base_v0.1", "see packages/base_v0.1/x and base_v0.1."))
        self.assertFalse(m("base_v0.1", text))

    def test_a_sphere_is_not_held_for_a_mention_but_is_for_what_it_requires(self):
        need = 'test -f "$ALCHEMY_REPO_ROOT/packages/base_v0.1/README.md"\n'
        self.submit("base", package("base", script=self.timed("base", 1.5)))
        self.submit("talks", package("talks", "sphere", script=self.timed("talks", 0), files={"a.json": '{"member": "packages/base_v0.1/README.md"}\n'}))
        self.submit("needs", package("needs", "sphere", script=need + self.timed("needs", 0), parallel={"requires": ["packages/base_v0.1"]}))
        out = self.runner().poll_git(force=True)
        self.assertEqual(set(self.verdicts(out).values()), {"PASS"})
        self.assertLess(self.span("talks")[1], self.span("base")[1])        # the sphere did not wait for the package
        self.assertGreater(self.span("needs")[0], self.span("base")[1])
        self.assertEqual(self.log("not-yet"), [])

    def test_a_sphere_that_needs_its_package_without_saying_so_still_passes(self):
        need = 'test -f "$ALCHEMY_REPO_ROOT/packages/base_v0.1/README.md"\n'
        self.submit("base", package("base", script=self.timed("base", 1)))
        self.submit("quiet", package("quiet", "sphere", script=need))
        out = self.runner().poll_git(force=True)
        self.assertEqual(self.verdicts(out), {"base": "PASS", "quiet": "PASS"})
        self.assertEqual(len(self.log("not-yet")), 1)

    def test_two_for_the_same_path_do_not_run_together(self):
        self.submit("twin", package("twin", script=self.timed("one", 1)))
        self.submit("twin", package("twin", script=self.timed("two", 1)))
        self.runner().poll_git(force=True)
        self.assertFalse(self.together("one", "two"))
        self.assertGreater(self.span("two")[0], self.span("one")[1])

    def test_the_state_says_who_runs_where_and_who_waits_for_whom(self):
        look = "cp %s/runner-state.json %s/state.json\n" % (self.root, self.marks)
        self.submit("base", package("base", script="sleep 1\n" + look))
        self.submit("user", package("user", files={"x.txt": "base_v0.1\n"}))
        self.runner().poll_git(force=True)
        d = json.loads((self.marks / "state.json").read_text())
        self.assertEqual(d["status"], "git-running")
        self.assertEqual([(s["slot"], s["submission_id"].split("-")[2]) for s in d["slots"]], [(1, "base")])
        self.assertEqual(len(d["held"]), 1)
        self.assertIn("mentions base_v0.1", list(d["held"].values())[0])
        self.assertEqual((d["parallel"], d["confirm_failures"]), (3, "exclusive"))
        self.assertEqual(json.loads((self.root / "runner-state.json").read_text())["status"], "git-idle")


class Withdrawn(Case):
    def withdraw(self, *args):
        cp = subprocess.run([sys.executable, str(TOOL), "--repo", str(self.seed), "--json", *args],
                            text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        return cp.returncode, json.loads(cp.stdout) if cp.stdout.strip() else cp.stderr

    def test_a_withdrawn_submission_is_not_built_and_gets_a_receipt(self):
        old = self.submit("thing", package("thing", script="echo x >> %s/runs\n" % self.marks))
        new = self.submit("thing2", package("thing2"))
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw", old, "--reason", "replaced")
        self.assertEqual((rc, [x["submission_id"] for x in said["withdrawn"]]), (0, [old]))
        r = self.runner()
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"thing2": "PASS"})
        self.assertFalse((self.marks / "runs").exists())
        receipt = json.loads(self.main_file(f"autobuild/receipts/{old}.json"))
        self.assertEqual((receipt["status"], receipt["withdrawn_by"], receipt["reason"]), ("WITHDRAWN", "T", "replaced"))
        self.assertIsNone(self.main_file("packages/thing_v0.1/README.md"))
        self.assertEqual(json.loads(self.main_file(f"autobuild/receipts/{new}.json"))["status"], "PASS")
        self.assertEqual(r.poll_git(force=True), [])
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw", old)  # it has its receipt now
        self.assertEqual(rc, 2)
        self.assertIn("already built", said["error"])

    def test_withdraw_older_keeps_the_newest_of_that_package_and_of_that_producer(self):
        d44 = self.submit("as400", package("as400", version="0.1-dev44"))
        d45 = self.submit("as400", package("as400", version="0.1-dev45"))
        d46 = self.submit("as400", package("as400", version="0.1-dev46"))
        sphere = self.submit("as400_sphere", package("as400_sphere", "sphere"))
        theirs = self.submit("as400", package("as400", version="0.1-dev9"), by="U")
        rc, said = self.withdraw("--submitted-by", "T", "--list-waiting")
        self.assertEqual([x["submission_id"] for x in said["waiting"]], [d44, d45, d46, sphere])
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw-older", "--package-name", "as400", "--dry-run")
        self.assertEqual((said["status"], [x["submission_id"] for x in said["withdrawn"]]), ("DRY_RUN", [d44, d45]))
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw-older", "--package-name", "as400")
        self.assertEqual((rc, [x["submission_id"] for x in said["withdrawn"]]), (0, [d44, d45]))
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw-older", "--package-name", "as400")
        self.assertEqual(said["withdrawn"], [])                             # again: nothing left to take out
        out = self.verdicts(self.runner().poll_git(force=True))
        self.assertEqual(out, {"as400": "PASS", "as400_sphere": "PASS"})    # dev46, the sphere, and U's own
        self.assertEqual(len(self.results()["as400"]), 2)
        for sid, status in ((d44, "WITHDRAWN"), (d45, "WITHDRAWN"), (d46, "PASS"), (theirs, "PASS")):
            self.assertEqual(json.loads(self.main_file(f"autobuild/receipts/{sid}.json"))["status"], status)
        self.assertEqual(git("for-each-ref", "refs/alchemy-submit-tool/", cwd=self.seed), "")

    def test_nobody_withdraws_for_someone_else_by_mistake(self):
        theirs = self.submit("thing", package("thing"), by="U")
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw", theirs)
        self.assertEqual(rc, 2)
        self.assertIn("not submitted by T", said["error"])
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw", theirs, "--any-owner")
        self.assertEqual(rc, 0)
        rc, said = self.withdraw("--submitted-by", "T", "--withdraw", "20260101T000000Z-T-nothing-000000")
        self.assertIn("no such waiting submission", said["error"])

    def test_submitting_with_withdraw_older_sends_the_new_one_and_takes_out_the_old(self):
        git("checkout", "-q", "main", cwd=self.seed)
        made = []
        for v in ("0.1-dev1", "0.1-dev2"):
            src = self.tmp / ("src-" + v)
            for rel, data in package("tool", version=v).items():
                (src / rel).parent.mkdir(parents=True, exist_ok=True)
                (src / rel).write_text(data)
            rc, said = self.withdraw("--submitted-by", "T", "--package", str(src), *(["--withdraw-older"] if made else []))
            self.assertEqual((rc, said["status"]), (0, "SUBMITTED"))
            made.append(said)
        self.assertEqual(made[1]["withdrawn"], [made[0]["submission_id"]])
        self.assertEqual(self.verdicts(self.runner().poll_git(force=True)), {"tool": "PASS"})
        self.assertIsNotNone(self.main_file("packages/tool_v0.1-dev2/README.md"))
        self.assertIsNone(self.main_file("packages/tool_v0.1-dev1/README.md"))

    def test_listing_what_is_pending_writes_nothing(self):
        old = self.submit("thing", package("thing"))
        self.withdraw("--submitted-by", "T", "--withdraw", old)
        mod = load()
        self.assertEqual(mod.list_pending(mod.load_config(str(self.config()))), [])
        self.assertIsNone(self.main_file(f"autobuild/receipts/{old}.json"))

    def test_one_that_is_already_running_is_finished(self):
        sid = self.submit("slow", package("slow", script=self.timed("slow", 2)))
        r = self.runner()
        import threading
        out = []
        t = threading.Thread(target=lambda: out.extend(r.poll_git(force=True)))
        t.start()
        until = time.monotonic() + 30
        while not (self.marks / "slow.begin").exists() and time.monotonic() < until:
            time.sleep(0.05)
        self.withdraw("--submitted-by", "T", "--withdraw", sid)
        t.join(60)
        self.assertEqual(self.verdicts(out), {"slow": "PASS"})
        self.assertEqual(json.loads(self.main_file(f"autobuild/receipts/{sid}.json"))["status"], "PASS")


class Service(Case):
    def test_one_slot_is_the_queue_of_v054(self):
        self.submit("slow", package("slow", script=self.timed("slow", 0.5)))
        self.submit("alone", package("alone", "sphere", script=self.timed("alone", 0.5)))
        old = self.submit("gone", package("gone"))
        subprocess.run([sys.executable, str(TOOL), "--repo", str(self.seed), "--submitted-by", "T", "--withdraw", old], check=True,
                       stdout=subprocess.PIPE)
        r = self.runner(parallel=1)
        out = r.poll_git(force=True)
        self.assertEqual([self.name(s) for s, _ in out], ["alone", "slow"])  # v0.5.4: spheres first, one at a time
        self.assertFalse(self.together("alone", "slow"))
        self.assertFalse((self.root / "slots").exists())
        self.assertEqual(json.loads(self.main_file(f"autobuild/receipts/{old}.json"))["status"], "WITHDRAWN")

    def test_the_real_entry_point_starts_and_empties_the_queue(self):
        for n in ("a", "b", "c"):
            self.submit(n, package(n, script=self.timed(n, 1)))
        path = self.config()
        cp = subprocess.run([sys.executable, str(SCRIPT), "--config", str(path), "--once"], text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=300)
        self.assertEqual(cp.returncode, 0, cp.stderr)
        self.assertEqual(sorted(self.results()), ["a", "b", "c"])
        self.assertEqual(self.most_at_once(["a", "b", "c"]), 3)
        cp = subprocess.run([sys.executable, str(SCRIPT), "--config", str(path), "--status"], text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=60)
        self.assertIn("queue.log", cp.stdout)
        self.assertIn('"event": "finish"', cp.stdout)

    def test_stopping_ends_the_slots_and_what_they_started(self):
        pid = self.marks / "pid"
        self.submit("long", package("long", script=f"echo $$ > {pid}\nsleep 300\n", timeout=600))
        r = self.runner()
        c = r.c
        self.mod._v3.sync_repo(c)
        sub = self.mod._v3.git_pending_submissions(c)[0]
        r._start(sub, 1, True, False)
        until = time.monotonic() + 60
        while not pid.exists() and time.monotonic() < until:
            time.sleep(0.05)
        self.assertTrue(alive(pid.read_text().strip()))
        r.stop_slots()
        time.sleep(0.5)
        self.assertFalse(alive(pid.read_text().strip()))
        self.assertEqual(r.running, {})
        self.assertIsNone(self.main_file(f"autobuild/receipts/{sub.name}.json"))    # no verdict: it runs again after a restart

    def test_a_slot_left_half_done_by_a_stopped_service_works_again(self):
        self.submit("a", package("a"))
        r = self.runner()
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"a": "PASS"})
        repo = self.root / "slots/1/repo"
        (repo / ".git/index.lock").write_text("")
        (repo / ".git/HEAD").write_text("garbage\n")
        self.submit("b", package("b"))
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"b": "PASS"})
        self.assertEqual(self.log("slot-crash"), [])
        self.assertEqual(self.log("not-yet"), [])

    def test_what_a_test_leaves_running_in_its_rooms_is_ended_and_named(self):
        daemon = ("import os,sys,time\nif os.fork(): os._exit(0)\nos.setsid()\n"
                  "open(sys.argv[1],'w').write(str(os.getpid()))\ntime.sleep(300)\n")
        pid = self.marks / "left.pid"
        script = f"python3 tests/left.py {pid}\nwhile [ ! -s {pid} ]; do sleep 0.05; done\n"
        self.submit("leaver", package("leaver", script=script, files={"tests/left.py": daemon}))
        r = self.runner()
        self.assertTrue(r.rooms, "this machine cannot build the rooms: " + r.rooms_why)
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"leaver": "PASS"})
        self.assertFalse(alive(pid.read_text()))
        t = self.results()["leaver"][0]["tests"][0]
        self.assertIn("left.py", t["left_running"][0])
        self.assertIn("rooms", t)

    def test_bad_settings_stop_the_start(self):
        for bad in ({"parallel": 0}, {"parallel": "3"}, {"parallel": True}, {"sandbox": "yes"},
                    {"confirm_failures": "never"}, {"hold_for_mentions": "no"}):
            with self.assertRaises(ValueError, msg=str(bad)):
                self.runner(**bad)

    def test_a_slot_that_has_no_room_on_the_disk_is_not_used(self):
        for n in ("a", "b"):
            self.submit(n, package(n, script=self.timed(n, 1)))
        r = self.runner()
        r.tree_bytes = 1 << 60                                              # as if the checkout were larger than any disk
        self.assertEqual(self.verdicts(r.poll_git(force=True)), {"a": "PASS", "b": "PASS"})
        self.assertFalse(self.together("a", "b"))                           # no slot: one at a time, as before
        self.assertEqual(sorted(x["slot"] for x in self.log("slot-refused")), [1, 2, 3])


if __name__ == "__main__":
    unittest.main()
