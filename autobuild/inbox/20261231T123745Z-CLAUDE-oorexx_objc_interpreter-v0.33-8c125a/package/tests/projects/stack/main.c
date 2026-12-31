#include <stdio.h>
#include <string.h>
#include "stack.h"
struct sum { long total; int n; };
static void add(int v, void *c) { struct sum *s = c; s->total += v; s->n++; }
static int apply(stack_t_ *s, char op) { int b, a; if (!stack_pop(s, &b) || !stack_pop(s, &a)) return 0; switch (op) { case '+': stack_push(s, a + b); break; case '*': stack_push(s, a * b); break; case '-': stack_push(s, a - b); break; default: return 0; } return 1; }
int main(void) {
  stack_t_ *s = stack_new(); const char *e = "34+5*2-";
  for (; *e; e++) if (*e >= '0' && *e <= '9') stack_push(s, *e - '0'); else if (!apply(s, *e)) puts("bad");
  int r; stack_pop(s, &r); printf("%d %zu\n", r, stack_size(s));
  for (int i = 1; i <= 10; i++) stack_push(s, i * i);
  struct sum t = {0}; stack_each(s, add, &t); printf("%ld %d %d\n", t.total, t.n, stack_live);
  stack_free(s); printf("%d\n", stack_live); return 0;
}
