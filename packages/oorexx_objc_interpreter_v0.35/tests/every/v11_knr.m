#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int add(a, b) int a, b; { return a + b; } int noargs() { return 4; } inline static int sq(int x) { return x * x; } _Noreturn void die(int c) { printf("die\n"); exit(c); } int main(void) { printf("%d %d %d\n", add(2, 3), noargs(), sq(5)); int a = 1, b = 2; a = (b++, b * 2); printf("%d %d\n", a, b); int c = a ?: 9, d = 0 ?: 8; printf("%d %d\n", c, d); int i = 0, j = 10; for (; i < j; i++, j--) ; printf("%d %d\n", i, j); do i--; while (i > 0); printf("%d\n", i); a = b = c = 7; printf("%d\n", a + b + c); a ^= b; a |= 6; a <<= 2; a &= ~8; a %= 7; printf("%d\n", a); printf("%d\n", !!5 + !0); if (0) ; else puts("else"); ; ; die(0); }
