#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
typedef struct { uint32_t d[8]; int n; } Big; static void mulsmall(Big *b, uint32_t m) { uint64_t c = 0; for (int i = 0; i < b->n; i++) { c += (uint64_t)b->d[i] * m; b->d[i] = (uint32_t)c; c >>= 32; } if (c) b->d[b->n++] = (uint32_t)c; } static uint32_t divsmall(Big *b, uint32_t m) { uint64_t r = 0; for (int i = b->n; i--;) { r = r << 32 | b->d[i]; b->d[i] = (uint32_t)(r / m); r %= m; } while (b->n && !b->d[b->n - 1]) --b->n; return (uint32_t)r; }
int main(void) { Big f = {{1}, 1}; for (int i = 2; i <= 25; i++) mulsmall(&f, i); char s[64], *p = s + sizeof s; *--p = 0; while (f.n) *--p = "0123456789"[divsmall(&f, 10)]; puts(p); unsigned __int128 x = 1; for (int i = 1; i < 30; i++) x *= i; printf("%llu %llu\n", (unsigned long long)(x >> 64), (unsigned long long)x); return 0; }
