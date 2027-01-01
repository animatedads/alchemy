#include "mat.h"
#include <string.h>
static double tmp[N][N];
static void clear(void) { memset(tmp, 0, sizeof tmp); }
void mat_mul(const mat a, const mat b, mat out) { clear(); for (size_t i = 0; i < N; i++) for (size_t j = 0; j < N; j++) for (size_t k = 0; k < N; k++) tmp[i][j] += a[i][k] * b[k][j]; memcpy(out, tmp, sizeof tmp); }
void mat_map(mat m, unary f) { for (int i = 0; i < N; i++) for (int j = 0; j < N; j++) m[i][j] = f(m[i][j]); }
double mat_det(const mat m) { double d = 0; for (int i = 0; i < N; i++) { int a = (i + 1) % N, b = (i + 2) % N; d += m[0][i] * det2(m[1][a], m[1][b], m[2][a], m[2][b]); } return d; }
