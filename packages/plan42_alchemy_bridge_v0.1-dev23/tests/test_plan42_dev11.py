"""dev11 guards, found on model-written Plan42 (free-coder Rosetta run, 18 Dec 2026).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5).

* --validate said valid for a spec whose impl_use named an undefined
  capability (preferred.data.random_permutation); only --compatibility said
  runtime_unresolved.
* The Bash backend refused impl_use naming a routine (the Python and Rexx
  backends accept it).
* Bash // and % with variable operands went through a function call per
  operation (10001th prime did not finish in 5 minutes; now about 30 s).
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


def lit(v):
    return {"op": "literal", "value": v}


UNDEFINED_CAPABILITY = {"spec": "1.2", "module": "U", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
    {"op": "declare", "name": "cards", "value": {"op": "impl_use", "name": "preferred.data.random_permutation", "args": [lit(5)]}},
    {"op": "output", "expr": {"op": "call", "routine": "print", "args": [lit("x")]}}]}]}

DIVISION = {"spec": "1.2", "module": "Div", "nodes": [
    {"op": "routine", "name": "show", "params": ["a", "b"], "body": [
        {"op": "output", "expr": {"op": "format", "template": "{q} {r}", "args": {
            "q": {"op": "floordiv", "left": {"op": "var", "name": "a"}, "right": {"op": "var", "name": "b"}},
            "r": {"op": "mod", "left": {"op": "var", "name": "a"}, "right": {"op": "var", "name": "b"}}}}}]},
    {"op": "routine", "name": "main", "params": [], "body": [
        {"op": "impl_use", "name": "show", "args": [lit(-7), lit(2)]},
        {"op": "impl_use", "name": "show", "args": [lit(7), lit(-2)]},
        {"op": "impl_use", "name": "show", "args": [lit(-7), lit(-2)]},
        {"op": "impl_use", "name": "show", "args": [lit(6), lit(3)]},
        {"op": "impl_use", "name": "show", "args": [lit(1), lit(0)]}]}]}


def write(tmp, spec):
    p = Path(tmp) / "spec.json"
    p.write_text(json.dumps(spec), encoding="utf-8")
    return p


class Validate(unittest.TestCase):
    def test_undefined_capability_is_invalid(self):
        with tempfile.TemporaryDirectory() as tmp:
            r = subprocess.run([sys.executable, str(P42C), str(write(tmp, UNDEFINED_CAPABILITY)), "--validate"],
                               capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 4)
            rep = json.loads(r.stdout)
            self.assertEqual([c["name"] for c in rep["unknown_capabilities"]], ["preferred.data.random_permutation"])
            self.assertEqual([c["name"] for c in rep["external_calls"]], ["print"])


class BashDivisionAndRoutineImplUse(unittest.TestCase):
    def test_python_floor_semantics_and_zero_divisor(self):
        if not shutil.which("bash"):
            self.skipTest("needs bash")
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "p.sh"
            subprocess.run([sys.executable, str(P42C), str(write(tmp, DIVISION)), "--target", "bash", "-o", str(out)],
                           check=True, capture_output=True, timeout=60)
            r = subprocess.run(["bash", str(out)], capture_output=True, text=True, timeout=60)
            # Python: -7//2=-4 -7%2=1; 7//-2=-4 7%-2=-1; -7//-2=3 -7%-2=-1; 6//3=2 6%3=0; then ZeroDivisionError
            self.assertEqual(r.stdout.splitlines(), ["-4 1", "-4 -1", "3 -1", "2 0"])
            self.assertNotEqual(r.returncode, 0)
            self.assertIn("ZeroDivisionError", r.stderr)


class ContractStatus(unittest.TestCase):
    """dev12: every compatibility result names its Plan42 contract status
    (native/scaffold/emulated/unsupported) and whether it may be delivered."""
    def test_mapping(self):
        sys.path.insert(0, str(ROOT / "tools"))
        import plan42c
        self.assertEqual(plan42c.contract_status("native", "python3"), "native")
        self.assertEqual(plan42c.contract_status("emulated", "python3"), "emulated")
        self.assertEqual(plan42c.contract_status("degraded_but_reversible", "oorexx"), "scaffold")
        self.assertEqual(plan42c.contract_status("runtime_unresolved", "bash"), "unsupported")
        self.assertEqual(plan42c.contract_status("native", "rust"), "scaffold")

    def test_report_carries_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            out, compat = Path(tmp) / "p.sh", Path(tmp) / "c.json"
            subprocess.run([sys.executable, str(P42C), str(write(tmp, UNDEFINED_CAPABILITY)), "--target", "python3",
                            "-o", str(out), "--compatibility", str(compat)], capture_output=True, timeout=60)
            rep = json.loads(compat.read_text())
            self.assertEqual((rep["contract_status"], rep["deliverable"]), ("unsupported", False))


if __name__ == "__main__":
    unittest.main()
