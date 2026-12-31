#include "Pool.h"
#define T int
#define N Int
#include "list.inc"
#define T double
#define N Double
#include "list.inc"
static int made = 7;
double mean(const double *d, int n) { DoubleList l = { 0 }; IntList k = { 0 }; for (int i = 0; i < n; i++) { DoublePush(&l, d[i]); IntPush(&k, 1); } double r = DoubleSum(&l) / IntSum(&k); free(l.at); free(k.at); return r + made; }
