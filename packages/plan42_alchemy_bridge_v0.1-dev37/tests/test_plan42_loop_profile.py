import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import plan42_extended as p

REXX = os.environ.get("REXX_BIN") or shutil.which("rexx")


class LoopProfileTests(unittest.TestCase):
    def test_clause_roundtrips(self):
        cases = [
            "do i = 1 to n by 2 while i < 9",
            "do i = length('to') to n",
            "do i = 1 for 4 until done",
            "do item over items",
            "do forever",
            "use strict arg a, ., b",
            "arg first, second",
            "parse arg a ',' b, c +2 d",
        ]
        for source in cases:
            with self.subTest(source=source):
                node = p.clause(source)
                self.assertEqual(p.clause(p.render_clause(node)), node)

    def test_loop_duplicate_control_refused(self):
        with self.assertRaises(ValueError):
            p.clause("do i = 1 to 5 to 8")

    def test_modified_loop_and_argument_template(self):
        raw = b"parse arg a, b\ntotal = 0\ndo i = 1 to 5 by 2\n total = total + i\nend\nsay total\n"
        spec = p.lift(raw, "loop.rex")
        self.assertEqual(p.lower(spec), raw)
        for seg in spec["nodes"][0]["segments"]:
            n = seg["node"]
            if n["op"] == "rexx_loop":
                n["initial"]["text"] = "2"
        generated = p.lower(spec)
        self.assertIn(b"do I = 2 to 5 by 2", generated)
        if REXX:
            with tempfile.TemporaryDirectory() as td:
                root = Path(td)
                (root/"original.rex").write_bytes(raw)
                (root/"generated.rex").write_bytes(generated)
                a = subprocess.run([REXX, str(root/"original.rex"), "a", "b"],
                                   capture_output=True, check=True)
                b = subprocess.run([REXX, str(root/"generated.rex"), "a", "b"],
                                   capture_output=True, check=True)
                self.assertEqual(a.stdout.strip(), b"9")
                self.assertEqual(b.stdout.strip(), b"6")


if __name__ == "__main__":
    unittest.main()
