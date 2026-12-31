#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
static void mul(size_t n, size_t m, size_t k, const double a[n][m], const double b[m][k], double c[n][k]) { for (size_t i = 0; i < n; i++) for (size_t j = 0; j < k; j++) { c[i][j] = 0; for (size_t x = 0; x < m; x++) c[i][j] += a[i][x] * b[x][j]; } } static double trace(size_t n, double (*m)[n]) { double t = 0; for (size_t i = 0; i < n; i++) t += m[i][i]; return t; }
int main(void) { double a[2][3] = {{1, 2, 3}, {4, 5, 6}}, b[3][2] = {{1}, {0, 1}, {1, 1}}, c[2][2]; mul(2, 3, 2, a, b, c); printf("%g %g %g %g\n", c[0][0], c[0][1], c[1][0], c[1][1]); size_t n = 4; double (*h)[n] = malloc(sizeof(double[n][n])); for (size_t i = 0; i < n * n; i++) (*h)[i] = i; printf("%g %zu\n", trace(n, h), sizeof *h); free(h); return 0; }
