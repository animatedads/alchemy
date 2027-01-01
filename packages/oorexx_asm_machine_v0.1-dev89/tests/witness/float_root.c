/* float_root.c - square roots, single fused forms and rounding to whole numbers in a loop: the program the short way for these was measured with.
 * Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).
 * zig cc -target powerpc64-linux-musl -mcpu=ppc64 -O1 -static -fno-math-errno; the text is that of the x86-64 build (with -ffp-contract=fast -mfma). */
#include <stdio.h>
#include <math.h>
int main(void){ double s = 0; float acc = 0.0f, x = 0.37f; long n = 0;
  for (int i = 1; i <= 2000; i++) {
    double r = sqrt((double)i + 0.25); s += floor(r) + ceil(r * 0.5) + trunc(r * 3.0) + round(r);
    x = x * 0.999f + 0.0123f; float y = sqrtf(x + (float)(i & 7)); acc = fmaf(x, y, acc); acc = fmaf(-x, y, acc) + fmaf(y, y, -x);
    if (fabs(s) > 1e5) s = -s * 0.25; n += (long)r; }
  printf("%ld %.9f %.9f\n", n, s, (double)acc); return 0; }
