#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
typedef struct Node Node; struct Node { int v; Node *next; }; struct Out { struct In { int a[2]; } in; struct In *p; int (*f)(struct Out *); }; static int get(struct Out *o) { return o->in.a[1] + o->p->a[0]; } struct Big { long a[4]; }; struct Big mk(long s) { struct Big b; for (int i = 0; i < 4; i++) b.a[i] = s + i; return b; }
int main(void) { Node c = {3}, b = {2, &c}, a = {1, &b}; int s = 0; for (Node *n = &a; n; n = n->next) s = s * 10 + n->v; printf("%d\n", s); struct Out o = {{{1, 2}}, 0, get}; o.p = &o.in; printf("%d\n", o.f(&o)); struct Out o2 = o; o2.in.a[1] = 9; printf("%d %d\n", o.in.a[1], o2.f(&o2)); printf("%ld\n", mk(5).a[2]); struct Big x = mk(1), y; y = x; y.a[0]++; printf("%ld %ld %d\n", x.a[0], y.a[0], memcmp(&x, &x, sizeof x)); struct { int a; } arr[2] = {{1}, {2}}, *p = arr; printf("%d\n", (++p)->a); printf("%zu %zu\n", sizeof(Node), offsetof(Node, next)); struct Big *h = calloc(2, sizeof *h); h[1] = mk(7); printf("%ld\n", (h + 1)->a[3]); free(h); (a.v ? &a : &b)->v = 8; printf("%d\n", a.v); return 0; }
