#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
union U { int i; float f; unsigned char b[4]; struct { uint16_t lo, hi; }; }; typedef struct { enum { INT, STR } tag; union { int i; const char *s; }; } V; void show(V v) { if (v.tag == INT) printf("%d\n", v.i); else printf("%s\n", v.s); }
int main(void) { union U u; u.f = 1.0f; printf("%x %x %x\n", u.i, u.b[3], u.hi); u.lo = 1; printf("%x %zu\n", u.i, sizeof u); show((V){INT, .i = 4}); show((V){.tag = STR, .s = "hi"}); union { double d; uint64_t q; } w = {.d = 0.1}; printf("%016llx\n", (unsigned long long)w.q); union U z = {7}; printf("%d\n", z.i); return 0; }
