#include "mat.h"
#include <stdio.h>
static double half(double x) { return x / 2; }
int main(void) { mat a = {{1, 2, 0}, {0, 1, 4}, {5, 0, 1}}, id = {{1}, {0, 1}, {0, 0, 1}}, r; mat_mul(a, id, r); mat_print("a*i", r); mat_mul(a, a, r); mat_print("a*a", r); printf("%g %g\n", mat_det(a), mat_det(r)); mat_map(r, half); mat_print("half", r); return 0; }
