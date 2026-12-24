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
    def invoke(self, spec, target, engine, output, native_generator=None):
        argv = [sys.executable, str(BRIDGE), "compile", "--spec", spec,
                "--target", target, "--engine", engine, "--output", str(output)]
        if native_generator:
            argv += ["--native-generator", native_generator]
        run = subprocess.run(
            argv,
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
        """ChatGPT's dev7 guard.  dev14: the generator that emitted placeholders
        is retired, so the rule is tested on its own and the retired route is
        shown to refuse without touching the previous output."""
        sys.path.insert(0, str(ROOT / "tools"))
        import plan42_bridge
        stub = "/* routine main: not implemented in this generator */\n"
        self.assertEqual(plan42_bridge.native_output_problem(stub, "oorexx")[0], "native-incomplete")
        self.assertEqual(plan42_bridge.native_output_problem("def f(:\n", "python3")[0], "native-invalid")
        self.assertIsNone(plan42_bridge.native_output_problem("say 'ok'\n", "oorexx"))
        output = ROOT / "generated/plan42/estate_native_guard.rex"
        output.parent.mkdir(parents=True, exist_ok=True)
        sentinel = b"/* accepted previous output - must not be replaced */\n"
        output.write_bytes(sentinel)
        try:
            rc, obj = self.invoke("tools/safe_subset.plan42.json", "oorexx", "native",
                                  "generated/plan42/estate_native_guard.rex",
                                  native_generator="rexx")
            self.assertNotEqual(rc, 0, obj)
            self.assertEqual(obj["status"], "native-retired", obj)
            self.assertTrue(obj.get("no_silent_fallback"))
            self.assertEqual(output.read_bytes(), sentinel)
        finally:
            output.unlink(missing_ok=True)

    def test_native_oorexx_default_route_matches_canonical_compiler(self):
        """dev9 (Claude (Opus 5.5)): run_plan42 generates through plan42c by
        default, so the native ooRexx route and the canonical compiler emit the
        same program and the placeholder guard has nothing to refuse."""
        if not shutil.which("rexx"):
            self.skipTest("requires ooRexx 5.3 on the estate host")
        native_out = ROOT / "generated/plan42/estate_native_default.rex"
        canon_out = ROOT / "generated/plan42/estate_canonical.rex"
        try:
            rc, obj = self.invoke("tools/safe_subset.plan42.json", "oorexx", "native", native_out)
            self.assertEqual(rc, 0, obj)
            self.assertEqual(obj["engine"], "oorexx-native")
            rc2, obj2 = self.invoke("tools/safe_subset.plan42.json", "oorexx", "python", canon_out)
            self.assertEqual(rc2, 0, obj2)
            self.assertEqual(native_out.read_bytes(), canon_out.read_bytes())
            self.assertNotRegex(native_out.read_text(), r"(?i)not implemented")
        finally:
            native_out.unlink(missing_ok=True)
            canon_out.unlink(missing_ok=True)


if __name__ == "__main__":
    unittest.main()
