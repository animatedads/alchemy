#include <stdlib.h>
#include "stack.h"
struct stack { int *data; size_t n, cap; };
int stack_live = 0;
static void grow(struct stack *s) { s->cap = s->cap ? s->cap * GROW : FIRST; s->data = realloc(s->data, s->cap * sizeof *s->data); }
stack_t_ *stack_new(void) { stack_live++; return calloc(1, sizeof(struct stack)); }
void stack_push(stack_t_ *s, int v) { if (s->n == s->cap) grow(s); s->data[s->n++] = v; }
int stack_pop(stack_t_ *s, int *out) { if (!s->n) return 0; *out = s->data[--s->n]; return 1; }
size_t stack_size(const stack_t_ *s) { return s->n; }
void stack_each(const stack_t_ *s, visit_fn f, void *ctx) { for (size_t i = 0; i < s->n; i++) f(s->data[i], ctx); }
void stack_free(stack_t_ *s) { if (s) { free(s->data); free(s); stack_live--; } }
