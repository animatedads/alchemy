"""ooRexx r13938 target-selection and fail-closed emission regression."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import unittest

ROOT = Path(__file__).resolve().parent.parent
BRIDGE = ROOT / "tools" / "plan42_bridge.py"


class NativeRouteTests(unittest.TestCase):
    def invoke(self, spec, target, engine, output):
        run = subprocess.run(
            [sys.executable, str(BRIDGE), "compile", "--spec", spec,
             "--target", target, "--engine", engine, "--output", str(output)],
            cwd=ROOT, capture_output=True, text=True, timeout=70,
        )
        return run.returncode, json.loads(run.stdout)

    def test_automatic_python_generation_uses_canonical_compiler_with_rexx_installed(self):
        if not shutil.which("rexx"):
            self.skipTest("no ooRexx installed; estate qualification runs native test separately")
        rc, obj = self.invoke("tools/full_nodes.plan42.json", "python3", "auto",
                              "generated/plan42/estate_python.py")
        self.assertEqual(rc, 0, obj)
        self.assertEqual(obj["engine"], "python-canonical")
        self.assertFalse(obj["executed"])
        generated = ROOT / obj["output"]
        compile(generated.read_bytes(), str(generated), "exec")

    def test_native_oorexx_refuses_emitter_placeholder_and_keeps_old_output(self):
        if not shutil.which("rexx"):
            self.skipTest("requires ooRexx 5.3 on the estate host")
        output = ROOT / "generated/plan42/estate_native_guard.rex"
        output.parent.mkdir(parents=True, exist_ok=True)
        sentinel = b"/* accepted previous output - must not be replaced */\n"
        output.write_bytes(sentinel)
        try:
            rc, obj = self.invoke("tools/safe_subset.plan42.json", "oorexx", "native",
                                  "generated/plan42/estate_native_guard.rex")
            self.assertNotEqual(rc, 0, obj)
            self.assertEqual(obj["status"], "native-incomplete", obj)
            self.assertTrue(obj.get("no_silent_fallback"))
            self.assertEqual(output.read_bytes(), sentinel)
        finally:
            output.unlink(missing_ok=True)


if __name__ == "__main__":
    unittest.main()
