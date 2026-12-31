#ifndef STACK_H
#define STACK_H
#include <stddef.h>
#include "config.h"
typedef struct stack stack_t_;
typedef void (*visit_fn)(int value, void *ctx);
stack_t_ *stack_new(void);
void stack_push(stack_t_ *s, int v);
int stack_pop(stack_t_ *s, int *out);
size_t stack_size(const stack_t_ *s);
void stack_each(const stack_t_ *s, visit_fn f, void *ctx);
void stack_free(stack_t_ *s);
extern int stack_live;
#endif
