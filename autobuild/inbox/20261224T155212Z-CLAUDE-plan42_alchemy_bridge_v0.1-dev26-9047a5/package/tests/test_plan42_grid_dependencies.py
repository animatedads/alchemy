import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

BASE = Path(__file__).resolve().parents[1] / "tests/estate_emulator"


class GridDependencyTests(unittest.TestCase):
    def test_missing_dependencies_fail_before_grid_start(self):
        with tempfile.TemporaryDirectory() as root:
            result = subprocess.run(
                [sys.executable, str(BASE / "check_dependencies.py"), root],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 69)
            self.assertIn("alchemy_rto_core_v0.1-dev6/src/AlchemyClusteredApp.cls", result.stderr)

    def test_exact_pins_and_complete_inputs(self):
        lock = json.loads((BASE / "dependencies.json").read_text())
        with tempfile.TemporaryDirectory() as root:
            for package, paths in lock["packages"].items():
                for path in paths:
                    target = Path(root) / "packages" / package / path
                    target.parent.mkdir(parents=True, exist_ok=True)
                    if "." in target.name:
                        target.touch()
                    else:
                        target.mkdir(exist_ok=True)
            result = subprocess.run(
                [sys.executable, str(BASE / "check_dependencies.py"), root],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr)
