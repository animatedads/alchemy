#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
typedef struct { short r, c; } P; static P mv(P p, int d) { return (P){ p.r + (d == 0 ? -1 : d == 2 ? 1 : 0), p.c + (d == 1) - (d == 3) }; } static int f(int n) { return n <= 1 ? n : (n & 1) ? f(3 * n + 1 > 40 ? n / 2 : 3 * n + 1) + 1 : f(n >> 1) + 1; } int g = 1; static int bump(void) { return g *= 2; }
int main(void) { P p = {0}; const char *path = "012213"; for (const char *s = path; *s; s++) p = mv(p, *s - '0'); printf("%d %d %d\n", p.r, p.c, mv(p, 1).c); printf("%d\n", f(7)); int a = 0, b = 0, c; c = (a = 3, b = a + 2, a * b); printf("%d\n", c); if ((a > 2 && bump()) || bump()) g++; printf("%d\n", g); unsigned m = 0; for (int i = 0, j = 31; i < j; i += 3, --j) m |= 1u << j ^ 1u << i; printf("%x\n", m); do if (a-- == 2) break; while (a); printf("%d\n", a); return 0; }
