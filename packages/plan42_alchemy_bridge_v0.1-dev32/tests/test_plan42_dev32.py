"""dev32 (c2plan42 0.16): x = A ? B : C and A ? B : C as statements when a
branch has effects; a conditional assignment inside a larger expression
(a loop condition); (void)e statements run e once (BUG-058).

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
FIXTURE = ROOT / "tests" / "frontend" / "c_conditional.c"


def raw_reasons(spec):
    return [n.get("abstract") for n in nodes(spec, "impl")]


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class Conditional(unittest.TestCase):
    def test_fixture_against_gcc(self):
        with tempfile.TemporaryDirectory() as tmp:
            text = FIXTURE.read_text()
            nat = native(text, tmp)
            spec = lift(text, tmp)
            self.assertEqual(raw_reasons(spec), [])
            self.assertEqual(run(spec, "python3", tmp), nat)
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp), nat)

    def test_void_statement_runs_once(self):
        text = '#include <stdio.h>\nint main(void) { int x = 5; (void)x--; printf("%d\\n", x); return 0; }\n'
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
            self.assertEqual(run(spec, "python3", tmp), native(text, tmp))

    def test_unsafe_forms_stay_raw(self):
        text = ('#include <stdio.h>\nstruct rd { const unsigned char *rpos, *shend; };\n'
                '#define shgetc(f) (((f)->rpos != (f)->shend) ? *(f)->rpos++ : -1)\n'
                'int main(void) { int i = 1, c = 1, k; double d; const unsigned char t[] = "ab"; struct rd r = {t, t + 2};\n'
                '  d = c ? i++ : 0;\n'                              # the ?: is int, d is double
                '  i = c ? i++ : 0;\n'                              # the place is what the branch changes
                '  k = (c = shgetc(&r)) + (int)(r.rpos - t);\n'     # the rest reads what the branch changes
                '  return (int)d + i + k; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
        why = raw_reasons(spec)
        self.assertEqual(why.count("increment inside an expression, under &&, || or ?:"), 2)
        self.assertEqual(why.count("assignment inside an expression (=), under &&, || or ?:"), 1)


if __name__ == "__main__":
    unittest.main()
