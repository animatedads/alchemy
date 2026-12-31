#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int find(int g[3][3], int w) { int i, j; for (i = 0; i < 3; i++) for (j = 0; j < 3; j++) if (g[i][j] == w) goto found; return -1; found: return i * 10 + j; }
int main(void) { int g[3][3] = {{1, 2, 3}, {4, 5, 6}, {7, 8, 9}}; printf("%d %d\n", find(g, 6), find(g, 42)); int n = 0; again: n++; if (n < 5) goto again; printf("%d\n", n);
 { int k = 0; goto in; while (k < 3) { printf("loop %d\n", k); in: k++; } printf("k %d\n", k); } int r = 0; if (n == 5) goto fail; r = 1; fail: printf("r %d\n", r); return 0; }
