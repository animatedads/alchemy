#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#define swap(a, b) do { typeof(a) t_ = (a); (a) = (b); (b) = t_; } while (0)
#define ARRAY_SIZE(a) (sizeof(a) / sizeof((a)[0]))
#define container_of(p, t, m) ((t *)((char *)(p) - offsetof(t, m)))
struct link { struct link *next; }; struct item { int v; struct link l; }; int main(void) { int a = 1, b = 2; swap(a, b); printf("%d %d\n", a, b); __auto_type x = 2.5; printf("%g\n", x); int v[] = {1, 2, 3}; typeof(v[0]) s = 0; for (size_t i = 0; i < ARRAY_SIZE(v); i++) s += v[i]; printf("%d\n", s); struct item i1 = {5}, i2 = {6, {&i1.l}}; struct link *p = i2.l.next; printf("%d\n", container_of(p, struct item, l)->v); typeof(int *) q = &a; printf("%d\n", *q); const typeof(a) k = 3; printf("%d\n", k); return 0; }
