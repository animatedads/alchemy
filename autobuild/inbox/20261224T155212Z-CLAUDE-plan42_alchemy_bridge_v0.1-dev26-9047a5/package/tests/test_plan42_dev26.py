"""dev26: c2plan42 0.11 reads numeric and character literals from libclang's
evaluator.  0.10 and earlier read the literal's first token; a literal that a
macro in another file supplies (N, INT_MAX, EXIT_FAILURE) has no tokens there
and was lifted as 0 without a message.  Each runnable target must give the
standard output and exit status of the program gcc builds, or refuse.

Architecture: Tom Dyer.  Code: Claude (Opus 5.5), plan42-harvest chat,
24 Dec 2026.
"""
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_plan42_dev25 import GCC, REXX, libclang_ok, lift, native, run, nodes  # noqa: E402

HEADER = "#define N 4\n#define F 2.5\n#define CH 'z'\n#define BIG 0x10\n"
PROGRAM = r'''#include <stdio.h>
#include <stdlib.h>
#include <limits.h>
#include "h.h"
#define M 3
int main(void) {
    int s = 0;
    for (int i = 0; i < N; i++) s = s + M;
    double d = F * 2;
    unsigned long long u = 18446744073709551615ULL;
    printf("%d %d %d %d %d %d %d\n", s, (int)d, BIG, CH, INT_MAX, 'q', 017);
    printf("%d %d\n", '\xff', 'ab');
    if (u == 0) return 9;
    if (s > 100) exit(EXIT_SUCCESS);
    exit(EXIT_FAILURE);
}
'''


@unittest.skipUnless(GCC and libclang_ok(), "needs gcc and libclang")
class Literals(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        (Path(self.tmp) / "h.h").write_text(HEADER)

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_values(self):
        spec = lift(PROGRAM, self.tmp)
        values = {n["value"] for n in nodes(spec, "literal") if isinstance(n.get("value"), (int, float))}
        for v in (4, 2.5, 122, 16, 2147483647, 18446744073709551615, -1, 24930, 1):
            self.assertIn(v, values, v)
        self.assertEqual([n["code"] for n in nodes(spec, "exit")][-1], {"op": "literal", "value": 1})

    def test_against_gcc(self):
        nat = native(PROGRAM, self.tmp)
        self.assertEqual(nat[0], 1)
        self.assertEqual(nat[1], "12 5 16 122 2147483647 113 15\n-1 24930\n")
        spec = lift(PROGRAM, self.tmp)
        self.assertEqual(run(spec, "python3", self.tmp), nat)
        if REXX:
            self.assertEqual(run(spec, "oorexx", self.tmp), nat)
            self.assertEqual(run(spec, "classic_rexx", self.tmp), nat)

    def test_long_double_and_overflow_refused(self):
        """A long double literal has more range and precision than a Plan42
        number (0x1p10000L is inf as a double); a double that overflows has
        no JSON form.  Both stay raw."""
        spec = lift("int main(void) { long double a = 0x1p10000L; double b = 1e400; return 0; }\n", self.tmp)
        why = [n.get("abstract", "") for n in nodes(spec, "impl")]
        self.assertTrue(any("long double" in w for w in why), why)
        self.assertTrue(any(w == "floating literal" for w in why), why)


if __name__ == "__main__":
    unittest.main()
