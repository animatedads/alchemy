#ifndef MAT_H
#define MAT_H
#include <stddef.h>
#define N 3
typedef double mat[N][N];
typedef double (*unary)(double);
static inline double det2(double a, double b, double c, double d) { return a * d - b * c; }
void mat_mul(const mat a, const mat b, mat out);
void mat_map(mat m, unary f);
double mat_det(const mat m);
void mat_print(const char *label, const mat m);
#endif
