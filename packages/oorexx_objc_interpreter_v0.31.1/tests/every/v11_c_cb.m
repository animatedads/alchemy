#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
typedef void (*visit_fn)(void *ctx, int key, const char *val); struct kv { int k; char v[8]; }; static void each(const struct kv *a, size_t n, visit_fn f, void *ctx) { while (n--) f(ctx, a->k, a->v), a++; } struct acc { int sum; char *out; size_t left; }; static void collect(void *ctx, int k, const char *v) { struct acc *a = ctx; int w = snprintf(a->out, a->left, "%d:%s;", k, v); a->out += w; a->left -= w; a->sum += k; } static int apply(int (*f)(int), int x) { return f(x); } static int dbl(int x) { return x * 2; } static int (*table(int i))(int) { static int (*const t[])(int) = {dbl, abs}; return t[i]; }
int main(void) { struct kv d[] = {{1, "one"}, {2, "two"}, {3, "three"}}; char buf[64]; struct acc a = {.out = buf, .left = sizeof buf}; each(d, 3, collect, &a); printf("%s %d %zu\n", buf, a.sum, a.left); printf("%d %d\n", apply(table(0), 21), table(1)(-4)); void *p = (void *)(intptr_t)42; printf("%d\n", (int)(intptr_t)p); void (*v)(void) = (void (*)(void))dbl; printf("%d\n", ((int (*)(int))v)(8)); return 0; }
