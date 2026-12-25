import copy
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import plan42_extended as p


class ExtendedTests(unittest.TestCase):
    def test_constructs(self):
        examples = [
            "parse upper arg first ',' rest",
            "parse var item value +2 rest",
            "parse value x with a . b",
            "expose item.index count",
            "numeric digits 30",
            "numeric form engineering",
            "a.i = b~size() + 2",
            "x = f(a,,b)",
            "if x \\== 0 then do",
            "do while x > 0",
            "end",
            "signal on syntax name handler",
            "call work a, , b",
            "handler:",
            "::method run private",
        ]
        for text in examples:
            with self.subTest(text=text):
                n = p.clause(text)
                self.assertEqual(p.clause(p.render_clause(n)), n)

    def test_all_byte_values(self):
        raw = bytes(range(256))
        self.assertEqual(p.lower(p.lift(raw, "bytes.rex")), raw)

    def test_source_and_edit(self):
        raw = b"/* comment\r\n ::class Fake\r\n*/\r\n::routine f\r\nsay 1\r\n"
        s = p.lift(raw, "x.rex")
        self.assertEqual(p.lower(s), raw)
        seg = s["nodes"][0]["segments"][-1]
        seg["node"]["value"]["text"] = "2"
        self.assertEqual(p.lower(s), raw.replace(b"say 1", b"say 2"))

    def test_evidence_tamper(self):
        s = p.lift(b"say 1\n", "x.rex")
        s["nodes"][0]["segments"][0]["node_sha256"] = "0" * 64
        with self.assertRaises(ValueError):
            p.lower(s)

    def test_invalid_edit(self):
        s = p.lift(b"say 1\n", "x.rex")
        s["nodes"][0]["segments"][0]["node"]["value"]["text"] = "1\nsay 2"
        with self.assertRaises(ValueError):
            p.lower(s)

    def test_compiler_integration(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            inp, out = root/"spec.json", root/"out.rex"
            raw = b"parse arg a .\nsay a\n"
            inp.write_text(json.dumps(p.lift(raw, "x.rex")))
            cmd = [sys.executable, str(ROOT/"tools/plan42c.py"), str(inp)]
            subprocess.run(cmd+["--validate"], check=True, capture_output=True)
            subprocess.run(cmd+["--target", "oorexx", "-o", str(out)], check=True)
            self.assertEqual(out.read_bytes(), raw)
            self.assertEqual(subprocess.run(cmd+["--target", "python3"], capture_output=True).returncode, 5)

    def test_legacy_validator(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d)/"legacy.json"
            f.write_text(json.dumps({"spec": "1.2", "module": "x", "nodes": [{"op": "noop"}]}))
            subprocess.run([sys.executable, str(ROOT/"tools/plan42c.py"), str(f), "--validate"],
                           check=True, capture_output=True)

if __name__ == "__main__":
    unittest.main()
