import json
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

REXX = os.environ.get("REXX") or os.environ.get("REXX_BIN") or shutil.which("rexx")


@unittest.skipUnless(REXX, "set REXX to the qualified ooRexx executable")
class RuntimeTests(unittest.TestCase):
    def test_native_execution_and_edit(self):
        source = b"parse arg a ',' b\nnumeric digits 20\nn = 0\ndo while n < 3\n n = n + 1\nend\nsay a || ':' || b || ':' || n\n"
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            original, spec, generated = root/"original.rex", root/"spec.json", root/"generated.rex"
            original.write_bytes(source)
            s = p.lift(source, original.name)
            for seg in s["nodes"][0]["segments"]:
                if seg["node"]["op"] == "rexx_numeric":
                    seg["node"]["value"]["text"] = "30"
            spec.write_text(json.dumps(s))
            subprocess.run([sys.executable, str(ROOT/"tools/plan42c.py"), str(spec),
                            "--target", "oorexx", "-o", str(generated)], check=True)
            a = subprocess.run([REXX, str(original), "hello,world"], capture_output=True, check=True)
            b = subprocess.run([REXX, str(generated), "hello,world"], capture_output=True, check=True)
            self.assertEqual(a.stdout, b.stdout)
            self.assertEqual(b.stdout.strip(), b"hello:world:3")
