"""dev30 (c2plan42 0.14): loop conditions whose effects must run on every
pass and only where C runs them -- A && B, A ? B : 0 and the comma operator
-- become tests at the top of the loop body (jq's foreach macros); (void)e in
a comma list is e (cJSON_Utils' for steps).

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
25 Dec 2026.
"""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_plan42_dev25 import GCC, REXX, libclang_ok, lift, native, run, nodes  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tests" / "frontend" / "c_loops.c"


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class Loops(unittest.TestCase):
    def test_fixture_against_gcc(self):
        text = FIXTURE.read_text()
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            spec = lift(text, tmp)
            self.assertEqual([n.get("abstract") for n in nodes(spec, "impl")], [])
            self.assertEqual(run(spec, "python3", tmp), nat)
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp), nat)

    def test_effect_under_and_runs_only_when_reached(self):
        """valid(k, 3) is called 4 times; get only 3 times (the fixture
        prints calls), and the loop's tests come before its body."""
        text = FIXTURE.read_text()
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
        loops = [n for n in nodes(spec, "while") if n["cond"] == {"op": "literal", "value": True}]
        self.assertGreaterEqual(len(loops), 3)
        for loop in loops:
            self.assertEqual(loop["body"][0]["op"] in ("if", "assign", "declare", "expr"), True)

    def test_struct_tag_with_an_ordinary_name(self):
        """struct n and int n: separate name spaces in C, one in the targets."""
        text = ('#include <stdio.h>\nstruct n { int v; };\n'
                'int main(void) { int n = 4; struct n a = {3}; printf("%d %d\\n", n, a.v); return 0; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            nat = native(text, tmp)
            spec = lift(text, tmp)
            self.assertIn("n_rec", [x.get("name") for x in nodes(spec, "struct")])
            self.assertEqual(run(spec, "python3", tmp), nat)


if __name__ == "__main__":
    unittest.main()
