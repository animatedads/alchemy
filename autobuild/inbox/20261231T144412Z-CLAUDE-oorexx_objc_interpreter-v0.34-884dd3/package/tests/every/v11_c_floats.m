#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
typedef union { float f; struct { uint32_t man : 23, exp : 8, sign : 1; }; uint32_t u; } F; static float isqrt(float x) { float h = x * 0.5f; int32_t i = *(int32_t *)&x; i = 0x5f3759df - (i >> 1); x = *(float *)&i; return x * (1.5f - h * x * x); }
int main(void) { float t[] = {1.0f, -0.15625f, 1e10f, 0.0f}; for (int i = 0; i < 4; i++) { F f = {.f = t[i]}; printf("%08x %d %d %06x\n", f.u, f.sign, (int)f.exp - 127, f.man); } printf("%.6f\n", isqrt(4)); F n = {.u = 0x7f800000}; printf("%f\n", n.f); n.man = 1; printf("%d\n", n.f != n.f); return 0; }
