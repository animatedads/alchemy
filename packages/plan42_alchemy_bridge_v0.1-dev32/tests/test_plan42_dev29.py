"""dev29 (c2plan42 0.13): assignment and ++/-- inside an expression to a
place that is not a local scalar, when the place is computed without effects
and no call runs beside it; the hoisted local's name is its name in the spec
(0.12 read the outer x for an inner x renamed x__2); comparisons with nil
are identity on Rexx.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_plan42_dev25 import GCC, REXX, libclang_ok, lift, native, run, nodes  # noqa: E402
import plan42c  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tests" / "frontend" / "c_effects.c"


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class Effects(unittest.TestCase):
    def test_fixture_against_gcc(self):
        text = FIXTURE.read_text()
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            spec = lift(text, tmp)
            self.assertEqual([n.get("abstract") for n in nodes(spec, "impl")], [])
            self.assertEqual(run(spec, "python3", tmp), nat)
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp), nat)

    def test_shadowed_local(self):
        text = ('#include <stdio.h>\nint main(void) { int x = 1; { int x = 5; int y = x++ + 10;'
                ' printf("%d %d\\n", y, x); } printf("%d\\n", x); return 0; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            self.assertEqual(nat[1], "15 6\n1\n")
            self.assertEqual(run(lift(text, tmp), "python3", tmp), nat)

    def test_call_beside_stays_raw(self):
        """peek(a.n++): C finishes the increment before the call, and peek
        can read a.n; moving the increment after the statement would differ."""
        text = ('#include <stdio.h>\nstruct s { int n; };\nstatic struct s *gp;\n'
                'static int peek(int v) { return v * 100 + gp->n; }\n'
                'int main(void) { struct s a = {1}; gp = &a; int r = peek(a.n++); printf("%d %d\\n", r, a.n); return 0; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
        self.assertIn("increment inside an expression, to a place that is not a local scalar, with a call beside it",
                      [n.get("abstract") for n in nodes(spec, "impl")])


class NilOnRexx(unittest.TestCase):
    def test_identity(self):
        spec = {"spec": "1.10", "module": "N", "description": "nil.", "nodes": [
            {"op": "routine", "name": "main", "params": [], "body": [
                {"op": "declare", "name": "p", "value": {"op": "nil"}},
                {"op": "output", "expr": {"op": "eq", "left": "p", "right": {"op": "nil"}}},
                {"op": "output", "expr": {"op": "neq", "left": {"op": "literal", "value": "x"}, "right": {"op": "nil"}}}]}]}
        text = plan42c.backend_for("oorexx", plan42c.Plan42Program(spec)).compile()
        self.assertIn("(p == .nil)", text)
        self.assertNotIn("p42_cmp(p", text)
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(run(spec, "python3", tmp)[1].split(), ["True", "True"])
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp)[1].split(), ["True", "True"])


if __name__ == "__main__":
    unittest.main()
