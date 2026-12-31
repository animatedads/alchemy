#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#define STR(x) #x
#define XSTR(x) STR(x)
#define CAT(a, b) a##b
#define XCAT(a, b) CAT(a, b)
#define MAX(a, b) ({ __typeof__(a) _a = (a); __typeof__(b) _b = (b); _a > _b ? _a : _b; })
#define COLORS X(RED) X(GREEN) X(BLUE)
#define X(n) n,
enum color { COLORS };
#undef X
#define X(n) #n,
static const char *cn[] = { COLORS };
#undef X
#define VERSION 3
#if defined(VERSION) && VERSION >= 3 && !defined NOPE
#define OK 1
#elif 1
#error no
#endif
#if (1 ? 2 : 3) == 2 && 'a' == 97 && -1 < 0
#define T2 yes
#endif
#ifndef __has_feature
#define __has_feature(x) 0
#endif
#define EMPTY
#define DO(x) do { x; } while (0)
#define FOR_EACH(i, n) for (int i = 0; i < (n); i++)
#define self_ref self_ref + 1
#define F(x) x + G
#define G(x) x * 2
int main(void) { int var12 = 5, self_ref_v = 0; (void)self_ref_v; printf("%s %s %d %d\n", STR(VERSION), XSTR(VERSION), XCAT(var, 12), MAX(3 + 1, 2)); for (int i = 0; i < 3; i++) printf("%s=%d ", cn[i], i); printf("%d %s\n", OK, XSTR(T2)); if (OK) DO(puts("once")); else puts("never"); FOR_EACH(k, 2) printf("%d", k); printf("\n%s\n", STR("q\n" 'c')); printf("%d\n", F(3)(4)); printf("%d %s\n", __LINE__, __FILE__[0] ? "f" : ""); 
 printf("%d\n", __LINE__); printf("%d" EMPTY "\n", 1); return 0; }
