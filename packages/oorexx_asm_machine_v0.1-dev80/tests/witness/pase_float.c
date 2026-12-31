/* pase_float.c - arithmetic on double and float with a C library: the same source runs on this machine and on the chip,
 * and the two outputs must be the same text.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
static double series(int n) { double s = 0; int i; for (i = 1; i <= n; i++) s += 1.0 / ((double)i * i); return s; }
static double root(double x) { double g = x / 2; int i; for (i = 0; i < 30; i++) g = (g + x / g) / 2; return g; }
int main(int argc, char **argv) {
  double a = 1.5, b = 0.1, c; float f = 3.0f, g; long n; int i; volatile double zero = 0.0;
  c = a + b; printf("%.17g %.17g %.17g %.17g\n", c, a - b, a * b, a / b);
  g = f / 7.0f; printf("%.9g %.9g %f %e\n", (double)g, (double)(g * g), (double)g, (double)g);
  printf("%f %.3f %10.2f %e %g %g\n", 3.14159265358979, 2.5, -1234.567, 6.02214076e23, 1e-7, 123456789.0);
  printf("%.12f %.15g\n", series(1000), root(2.0));
  n = (long)(c * 1000000.0); printf("%ld %d %u\n", n, (int)-7.9, (unsigned)3e9);
  printf("%.1f %.1f %.1f %.1f\n", (double)123456789012345678L, (double)(float)16777217, (double)(unsigned long)-1, (double)-5);
  printf("%g %g %g %d %d\n", 1.0 / zero, -1.0 / zero, zero / zero * 0 == 0 ? 1.0 : 0.0, a < b, a >= b);
  printf("%.17g %.17g\n", strtod("0.30000000000000004", 0), atof("2.2250738585072014e-308") / 4);
  for (i = 1; i < argc; i++) printf("%s squared is %.10g\n", argv[i], atof(argv[i]) * atof(argv[i]));
  printf("%.6f %.6f %.6f\n", fabs(-2.5), floor(-2.5) + ceil(2.1), fmod(10.0, 3.0));
  return 0;
}
