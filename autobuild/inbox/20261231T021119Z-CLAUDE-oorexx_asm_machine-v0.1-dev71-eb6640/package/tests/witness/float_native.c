/* float_native.c - what this processor (any with IEEE 754 arithmetic) answers, for float_ppc.py.
 * One line in: operation, rounding mode of Power (0 nearest, 1 zero, 2 up, 3 down), three operands as 64 bits in hexadecimal.
 * One line out: the 64 bits of the result, and the flags X O U Z I (inexact, overflow, underflow, zero divide, invalid), or "-".
 * Underflow is told as this processor tells it (x86: after rounding); Power tells it before rounding, and the caller knows.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <stdio.h>
#include <string.h>
#include <fenv.h>
#include <math.h>
#include <stdint.h>
#pragma STDC FENV_ACCESS ON
static double d(uint64_t b) { double x; memcpy(&x, &b, 8); return x; }
static uint64_t b(double x) { uint64_t v; memcpy(&v, &x, 8); return v; }
int main(void) {
  char op[32]; int rn; unsigned long long a, c, e; static const int mode[4] = { FE_TONEAREST, FE_TOWARDZERO, FE_UPWARD, FE_DOWNWARD };
  while (scanf("%31s %d %llx %llx %llx", op, &rn, &a, &c, &e) == 5) {
    volatile double x = d(a), y = d(c), z = d(e), r = 0; volatile float fx, fy, fz, fr; uint64_t out = 0; int whole = 0;
    fesetround(mode[rn & 3]); feclearexcept(FE_ALL_EXCEPT);
    if (!strcmp(op, "fadd")) r = x + y; else if (!strcmp(op, "fsub")) r = x - y; else if (!strcmp(op, "fmul")) r = x * y;
    else if (!strcmp(op, "fdiv")) r = x / y; else if (!strcmp(op, "fsqrt")) r = sqrt(x);
    else if (!strcmp(op, "fmadd")) r = fma(x, y, z); else if (!strcmp(op, "fmsub")) r = fma(x, y, -z);
    else if (!strcmp(op, "fnmadd")) r = -fma(x, y, z); else if (!strcmp(op, "fnmsub")) r = -fma(x, y, -z);
    else if (!strcmp(op, "frsp")) { fr = (float)x; r = fr; }
    else if (!strcmp(op, "fcfid")) r = (double)(int64_t)a; else if (!strcmp(op, "fcfidu")) r = (double)(uint64_t)a;
    else if (!strcmp(op, "fcfids")) { fr = (float)(int64_t)a; r = fr; } else if (!strcmp(op, "fcfidus")) { fr = (float)(uint64_t)a; r = fr; }
    else if (!strcmp(op, "frin")) r = round(x); else if (!strcmp(op, "friz")) r = trunc(x); else if (!strcmp(op, "frip")) r = ceil(x); else if (!strcmp(op, "frim")) r = floor(x);
    else if (!strcmp(op, "fctid")) { out = (uint64_t)llrint(x); whole = 1; } else if (!strcmp(op, "fctidz")) { out = (uint64_t)(int64_t)x; whole = 1; }
    else { puts("-"); continue; }
    int f = fetestexcept(FE_ALL_EXCEPT); fesetround(FE_TONEAREST);
    printf("%016llx %s%s%s%s%s\n", (unsigned long long)(whole ? out : b(r)), f & FE_INEXACT ? "X" : "", f & FE_OVERFLOW ? "O" : "", f & FE_UNDERFLOW ? "U" : "", f & FE_DIVBYZERO ? "Z" : "", f & FE_INVALID ? "I" : "");
  }
  return 0;
}
