"""dev31 (c2plan42 0.15): memset(&x, 0, sizeof x) as a statement is
x = the zero value of its type; sizeof written by a macro in another file
(no tokens) lifts when the evaluator's value is the operand's size.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
25 Dec 2026.
"""
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_plan42_dev25 import GCC, REXX, libclang_ok, lift, native, run, nodes  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
FIXTURE = ROOT / "tests" / "frontend" / "c_memset.c"
HEADER = ROOT / "tests" / "frontend" / "c_memset.h"


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class Memset(unittest.TestCase):
    def test_fixture_against_gcc(self):
        with tempfile.TemporaryDirectory() as tmp:
            shutil.copy(HEADER, Path(tmp) / "c_memset.h")
            text = FIXTURE.read_text()
            nat = native(text, tmp)
            spec = lift(text, tmp)
            self.assertEqual([n.get("abstract") for n in nodes(spec, "impl")], [])
            self.assertEqual(run(spec, "python3", tmp), nat)
            if REXX:
                self.assertEqual(run(spec, "oorexx", tmp), nat)

    def test_partial_or_nonzero_stays_raw(self):
        text = ('#include <string.h>\nstruct s { int a; int b; };\n'
                'int main(void) { struct s x; memset(&x, 0, sizeof(int)); memset(&x, 1, sizeof x); return x.a; }\n')
        with tempfile.TemporaryDirectory() as tmp:
            spec = lift(text, tmp)
        why = [n.get("abstract") for n in nodes(spec, "impl")]
        self.assertEqual(why.count("C library function memset has no Plan42 form"), 2)


if __name__ == "__main__":
    unittest.main()
