#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
static int g; extern int g2; int g2 = 5; int x = 1; int next(void) { static int n = 10; return n++; } struct T { int v; }; int main(void) { printf("%d %d\n", g, g2); int x = 2; { int x = 3; { extern int x; printf("%d ", x); } printf("%d ", x); } printf("%d\n", x); printf("%d %d %d\n", next(), 0, 0); printf("%d\n", next()); struct T { char c; }; printf("%zu\n", sizeof(struct T)); for (int x = 0; x < 1; x++) { int x = 9; printf("%d\n", x); } int T = 4; struct T t = {1}; printf("%d %d\n", T, t.c); enum { A = 5, B, C = A + 10 }; printf("%d %d\n", B, C); register int r = 3; volatile int v = 4; printf("%d\n", r + v); typedef int num; { num num = 3; printf("%d\n", num); } return 0; }
