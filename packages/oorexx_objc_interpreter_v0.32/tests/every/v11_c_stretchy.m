#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
typedef struct { size_t len, cap; } Hdr;
#define hdr(a) ((Hdr *)(a) - 1)
#define len(a) ((a) ? hdr(a)->len : 0)
#define push(a, x) ((a) = grow((a), sizeof *(a)), (a)[hdr(a)->len++] = (x))
static void *grow(void *a, size_t w) { size_t n = len(a), c = a ? hdr(a)->cap : 0; if (n < c) return a; c = c ? c * 2 : 4; Hdr *h = realloc(a ? hdr(a) : NULL, sizeof(Hdr) + c * w); h->len = n; h->cap = c; return h + 1; }
int main(void) { int *v = NULL; for (int i = 0; i < 11; i++) push(v, i * i); int s = 0; for (size_t i = 0; i < len(v); i++) s += v[i]; printf("%zu %zu %d\n", len(v), hdr(v)->cap, s); free(hdr(v)); double *d = NULL; push(d, 1.5); push(d, 2.5); printf("%g\n", d[0] + d[1]); free(hdr(d)); return 0; }
