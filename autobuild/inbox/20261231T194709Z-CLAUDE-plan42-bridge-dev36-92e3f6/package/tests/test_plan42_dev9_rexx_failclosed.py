"""Rexx backends fail closed (dev9).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 18 Dec 2026.

Before dev9: PASS/ASSERT/DELETE were declared native for Rexx but had no
emitter, so they became a comment (a Python assert was skipped); and the ooRexx
p42_unresolved_impl / p42_raise helpers ended with EXIT inside a ::routine,
which only returns, so the program carried on with rc 0.
"""
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
P42C = ROOT / "tools" / "plan42c.py"

ASSERTS = {"spec": "1.1", "module": "FailClosed", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
    {"op": "declare", "name": "x", "value": {"op": "literal", "value": 3}},
    {"op": "pass"},
    {"op": "assert", "cond": {"op": "eq", "left": "x", "right": {"op": "literal", "value": 3}}},
    {"op": "output", "expr": {"op": "literal", "value": "first assert held"}},
    {"op": "assert", "cond": {"op": "eq", "left": "x", "right": {"op": "literal", "value": 4}},
     "message": {"op": "literal", "value": "x is not 4"}},
    {"op": "output", "expr": {"op": "literal", "value": "unreachable"}}]}]}

REFUSED = {"spec": "1.1", "module": "Refused", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
    {"op": "with", "items": [{"context": {"op": "call", "routine": "open", "args": [{"op": "literal", "value": "x"}]}}],
     "body": [{"op": "output", "expr": {"op": "literal", "value": "inside"}}]},
    {"op": "output", "expr": {"op": "literal", "value": "unreachable"}}]}]}

# try lowered with SIGNAL: a RETURN in a try that has FINALLY would skip the
# FINALLY, and a try inside a loop would end the loop -- both are refused
TRY_RETURN = {"spec": "1.1", "module": "TryReturn", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
    {"op": "try", "body": [{"op": "return", "value": {"op": "literal", "value": 1}}],
     "catches": [], "finally": [{"op": "output", "expr": {"op": "literal", "value": "finally ran"}}]}]}]}
TRY_IN_LOOP = {"spec": "1.1", "module": "TryLoop", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
    {"op": "for_range", "var": "i", "from": {"op": "literal", "value": 0}, "to": {"op": "literal", "value": 3},
     "body": [{"op": "try", "body": [{"op": "output", "expr": "i"}], "catches": [],
               "finally": [{"op": "pass"}]}]}]}]}


class RexxFailClosed(unittest.TestCase):
    def build(self, spec, target, tmp):
        src = tmp / "spec.json"
        src.write_text(json.dumps(spec), encoding="utf-8")
        out = tmp / ("prog." + target)
        compat = tmp / "compat.json"
        subprocess.run([sys.executable, str(P42C), str(src), "--target", target, "-o", str(out),
                        "--compatibility", str(compat)], capture_output=True, text=True, timeout=60)
        return out, json.loads(compat.read_text())

    def run_rexx(self, prog):
        return subprocess.run(["rexx", str(prog)], capture_output=True, text=True, timeout=60)

    def test_failed_assert_stops_the_program(self):
        if not shutil.which("rexx"):
            self.skipTest("needs ooRexx")
        for target in ("oorexx", "classicrexx"):
            with self.subTest(target=target), tempfile.TemporaryDirectory() as tmp:
                prog, compat = self.build(ASSERTS, target, Path(tmp))
                self.assertEqual(compat["status"], "native", compat)
                r = self.run_rexx(prog)
                self.assertIn("first assert held", r.stdout)
                self.assertIn("x is not 4", r.stdout)
                self.assertNotIn("unreachable", r.stdout)
                self.assertNotEqual(r.returncode, 0)

    def test_refused_statement_is_fatal_and_reported_high(self):
        if not shutil.which("rexx"):
            self.skipTest("needs ooRexx")
        for target in ("oorexx", "classicrexx"):
            with self.subTest(target=target), tempfile.TemporaryDirectory() as tmp:
                prog, compat = self.build(REFUSED, target, Path(tmp))
                self.assertEqual(compat["status"], "runtime_unresolved", compat)
                self.assertIn("refused_statement", {i["kind"] for i in compat["issues"]})
                r = self.run_rexx(prog)
                self.assertNotIn("unreachable", r.stdout)
                self.assertNotEqual(r.returncode, 0)

    def test_try_that_signal_cannot_carry_is_refused(self):
        if not shutil.which("rexx"):
            self.skipTest("needs ooRexx")
        for spec in (TRY_RETURN, TRY_IN_LOOP):
            for target in ("oorexx", "classicrexx"):
                with self.subTest(module=spec["module"], target=target), tempfile.TemporaryDirectory() as tmp:
                    prog, compat = self.build(spec, target, Path(tmp))
                    self.assertEqual(compat["status"], "runtime_unresolved", compat)
                    self.assertIn(("try", "high"), {(i["op"], i["severity"]) for i in compat["issues"]})
                    r = self.run_rexx(prog)
                    self.assertIn("unresolved", r.stdout)
                    self.assertNotEqual(r.returncode, 0)


class VocabularyValidation(unittest.TestCase):
    """dev9: an invented node (a model writing Plan42) must be caught by
    --validate and must fail when reached; it was emitted as `pass`/None."""
    BAD = {"spec": "1.2", "module": "Bad", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
        {"op": "output", "expr": {"op": "literal", "value": "before"}},
        {"op": "frobnicate", "x": 1},
        {"op": "output", "expr": {"op": "literal", "value": "unreachable"}}]}]}

    def test_validate_reports_unknown_op(self):
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "bad.json"
            src.write_text(json.dumps(self.BAD), encoding="utf-8")
            r = subprocess.run([sys.executable, str(P42C), str(src), "--validate"], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 4)
            report = json.loads(r.stdout)
            self.assertFalse(report["valid"])
            self.assertEqual([u["op"] for u in report["unknown_ops"]], ["frobnicate"])

    def test_unknown_op_fails_when_reached_in_python(self):
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "bad.json"
            src.write_text(json.dumps(self.BAD), encoding="utf-8")
            out = Path(tmp) / "bad.py"
            compat = Path(tmp) / "compat.json"
            subprocess.run([sys.executable, str(P42C), str(src), "--target", "python3", "-o", str(out),
                            "--compatibility", str(compat)], capture_output=True, text=True, timeout=60)
            self.assertIn("unknown_op", {i["kind"] for i in json.loads(compat.read_text())["issues"]})
            r = subprocess.run([sys.executable, str(out)], capture_output=True, text=True, timeout=60)
            self.assertIn("before", r.stdout)
            self.assertNotIn("unreachable", r.stdout)
            self.assertNotEqual(r.returncode, 0)

    def test_estate_examples_are_valid(self):
        for f in sorted((ROOT / "examples").glob("*.plan42.json")) + sorted((ROOT / "tests").glob("regression_*.plan42.json")):
            with self.subTest(spec=f.name):
                r = subprocess.run([sys.executable, str(P42C), str(f), "--validate"], capture_output=True, text=True, timeout=60)
                self.assertEqual(r.returncode, 0, r.stdout)


if __name__ == "__main__":
    unittest.main()
