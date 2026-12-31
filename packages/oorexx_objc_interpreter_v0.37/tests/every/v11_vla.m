#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int sum(int n, int m, int a[n][m]) { int s = 0; for (int i = 0; i < n; i++) for (int j = 0; j < m; j++) s += a[i][j]; return s; }
void show(size_t n, const int v[static n]) { for (size_t i = 0; i < n; i++) printf("%d ", v[i]); printf("\n"); }
int main(void) { int n = 3, m = 4; int a[n][m]; for (int i = 0; i < n; i++) for (int j = 0; j < m; j++) a[i][j] = i * j;
 printf("%d %zu %zu\n", sum(n, m, a), sizeof a, sizeof a[0]); int v[n + 2]; memset(v, 0, sizeof v); v[2] = 7; show(n + 2, v);
 int (*p)[m] = a; printf("%d\n", p[2][3]); typedef int row[m]; row r; m = 9; printf("%zu\n", sizeof(r) / sizeof(int)); return 0; }
