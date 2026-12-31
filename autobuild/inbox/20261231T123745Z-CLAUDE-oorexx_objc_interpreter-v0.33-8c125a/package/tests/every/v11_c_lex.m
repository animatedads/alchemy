#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
#define TOKENS T(PLUS, '+') T(STAR, '*') T(LP, '(') T(RP, ')')
typedef enum { NUMT = 256, ENDT,
#define T(n, c) n = c,
 TOKENS
#undef T
} Tok; static const char *s; static Tok tok; static long val; static const char *nm(Tok t) { switch (t) {
#define T(n, c) case n: return #n;
 TOKENS
#undef T
 case NUMT: return "num"; default: return "end"; } } static void next(void) { while (*s == ' ') s++; if (*s >= '0' && *s <= '9') { char *e; val = strtol(s, &e, 0); s = e; tok = NUMT; } else tok = *s ? (Tok)*s++ : ENDT; } static long expr(int p) { long v; if (tok == LP) { next(); v = expr(0); next(); } else { v = val; next(); } for (;;) { int q = tok == PLUS ? 1 : tok == STAR ? 2 : 0; if (!q || q <= p) return v; next(); long r = expr(q); v = q == 1 ? v + r : v * r; } }
int main(void) { s = "2 + 0x10*(1+010) + 3"; const char *k = s; next(); printf("%ld\n", expr(0)); s = k; do { next(); printf("%s ", nm(tok)); } while (tok != ENDT); printf("\n"); return 0; }
