"""Bash and C backends fail closed (dev10).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 18 Dec 2026.

Before dev10 both backends lowered what they could not carry to a comment or
a default value; programs printed wrong output with rc 0 (Bash: 0 of 9
reference cases, C: 2 of 9 with two silent wrong answers).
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
SCALARS = ROOT / "examples" / "py_scalars.plan42.json"
EXPECTED = ["55", "noisy 5", "noisy -3", "A B C F", "short circuit kept", "p2lanplan", "6",
            "-4 2 -4 32", "3", "fib7 is big (13)", "found y", "10", "7", "4", "1"]
DICT_INDEX = {"spec": "1.2", "module": "D", "nodes": [{"op": "routine", "name": "main", "params": [], "body": [
    {"op": "declare", "name": "d", "value": {"op": "literal", "value": {"k": "v"}}},
    {"op": "output", "expr": {"op": "literal", "value": "before"}},
    {"op": "output", "expr": {"op": "index", "obj": {"op": "var", "name": "d"}, "index": {"op": "literal", "value": "k"}}}]}]}


def build(spec_path, target, out, compat):
    return subprocess.run([sys.executable, str(P42C), str(spec_path), "--target", target, "-o", str(out),
                           "--compatibility", str(compat)], capture_output=True, text=True, timeout=120)


class BashBackend(unittest.TestCase):
    def test_scalar_program_matches_python(self):
        if not shutil.which("bash"):
            self.skipTest("needs bash")
        with tempfile.TemporaryDirectory() as tmp:
            out, compat = Path(tmp) / "p.sh", Path(tmp) / "c.json"
            build(SCALARS, "bash", out, compat)
            self.assertEqual(json.loads(compat.read_text())["status"], "native")
            r = subprocess.run(["bash", str(out)], capture_output=True, text=True, timeout=120)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(r.stdout.splitlines(), EXPECTED)

    def test_dict_value_refused_loudly(self):
        if not shutil.which("bash"):
            self.skipTest("needs bash")
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "d.json"
            src.write_text(json.dumps(DICT_INDEX), encoding="utf-8")
            out, compat = Path(tmp) / "p.sh", Path(tmp) / "c.json"
            build(src, "bash", out, compat)
            report = json.loads(compat.read_text())
            self.assertEqual(report["status"], "runtime_unresolved")
            r = subprocess.run(["bash", str(out)], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 99)
            self.assertIn("unresolved", r.stdout)


class CBackend(unittest.TestCase):
    def test_dict_index_refused_not_printed_empty(self):
        cc = shutil.which("cc") or shutil.which("gcc")
        if not cc:
            self.skipTest("needs a C compiler")
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / "d.json"
            src.write_text(json.dumps(DICT_INDEX), encoding="utf-8")
            out, compat = Path(tmp) / "p.c", Path(tmp) / "c.json"
            build(src, "c", out, compat)
            self.assertEqual(json.loads(compat.read_text())["status"], "runtime_unresolved")
            exe = Path(tmp) / "p.bin"
            subprocess.run([cc, "-std=c11", "-w", "-o", str(exe), str(out)], check=True, timeout=120)
            r = subprocess.run([str(exe)], capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 99)
            self.assertIn("unresolved", r.stdout)


class RexxScalars(unittest.TestCase):
    def test_short_circuit_floor_division_and_text_plus(self):
        if not shutil.which("rexx"):
            self.skipTest("needs ooRexx")
        for target in ("oorexx", "classicrexx"):
            with self.subTest(target=target), tempfile.TemporaryDirectory() as tmp:
                out, compat = Path(tmp) / "p.rex", Path(tmp) / "c.json"
                build(SCALARS, target, out, compat)
                r = subprocess.run(["rexx", str(out)], capture_output=True, text=True, timeout=120)
                self.assertEqual(r.returncode, 0, r.stdout[-400:])
                self.assertEqual(r.stdout.splitlines(), EXPECTED)


if __name__ == "__main__":
    unittest.main()
