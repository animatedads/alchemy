"""dev27: --compatibility reports a spec that fails --validate as not
deliverable (status runtime_unresolved, contract unsupported).  dev26 and
earlier judged only what the backend could carry: a model-written spec with
invoke {"routine": ...} (the field is "callee") was "native" on python3 while
its lowering raised NotImplementedError.  The free-coder Rosetta run records
this status beside every Haiku spec.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.
"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import plan42c  # noqa: E402


def spec(label, invoke):
    return {"spec": label, "module": "T", "description": "dev27 test.", "nodes": [
        {"op": "routine", "name": "main", "params": [], "body": [
            {"op": "output", "expr": {"op": "literal", "value": "hi"}}]},
        invoke]}


class Compatibility(unittest.TestCase):
    def report(self, s):
        return plan42c.target_compatibility(plan42c.Plan42Program(s), "python3")

    def test_valid_spec_is_native(self):
        r = self.report(spec("1.9", {"op": "invoke", "callee": "main", "args": []}))
        self.assertEqual(r["status"], "native")
        self.assertTrue(r["deliverable"])

    def test_field_problem_is_not_deliverable(self):
        r = self.report(spec("1.9", {"op": "invoke", "routine": "main", "args": []}))
        self.assertEqual(r["status"], "runtime_unresolved")
        self.assertFalse(r["deliverable"])
        self.assertEqual([i["kind"] for i in r["issues"]], ["invalid_spec"])
        self.assertIn("field problem", r["issues"][0]["reason"])

    def test_wrong_label_is_not_deliverable(self):
        r = self.report(spec("1.1", {"op": "invoke", "callee": "main", "args": []}))
        self.assertFalse(r["deliverable"])
        self.assertIn("newer than the spec label", r["issues"][0]["reason"])


if __name__ == "__main__":
    unittest.main()
