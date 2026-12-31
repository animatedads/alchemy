#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int main(void) { unsigned char c = 250; c += 10; printf("%d\n", c); signed char s = (signed char)200; printf("%d\n", s); unsigned u = 1; int i = -2; printf("%d %u\n", u + i > 0, u + i); printf("%d\n", -1 < 1u); short sh = (short)70000; printf("%d\n", sh); printf("%d %d\n", -7 / 2, -7 % 2); printf("%d\n", (int)-3.9); printf("%u\n", (unsigned)3e9); printf("%lld\n", (long long)INT_MAX + 1); printf("%d\n", (bool)0.3); char a = 'a'; printf("%zu %zu\n", sizeof(a + 1), sizeof(+a)); printf("%d\n", ~0u == UINT_MAX); printf("%d\n", -1 >> 1); uint16_t x = 0xffff; printf("%d\n", x * 2); printf("%f %f\n", 1 / 2 * 2.0, 1 / 2.0 * 2); long double ld = 1.0L / 3; printf("%.12Lf\n", ld); __int128 big = (__int128)1 << 100; printf("%llx\n", (unsigned long long)(big >> 64)); unsigned long long m = ~0ULL; printf("%.0f\n", (double)m); float ff = 16777217; printf("%.1f\n", ff); return 0; }
