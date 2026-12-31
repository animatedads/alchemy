#ifndef VM_H
#define VM_H
#include <stdint.h>
#include <stdio.h>
#ifndef VM_STACK
# define VM_STACK 64
#endif
enum op {
#define OP(n, a, s) OP_##n,
#include "ops.def"
#undef OP
    OP_COUNT
};
typedef int32_t word;
struct vm; typedef struct vm vm_t;
typedef void (*vm_trap)(vm_t *, const char *why, void *ctx);
struct frame { word ret, base; };
struct vm { const word *code; size_t len; word pc, sp, fp, base; word stack[VM_STACK]; struct frame frames[8]; vm_trap trap; void *ctx; void (*out)(void *ctx, word); unsigned long ticks; union { struct { unsigned halted : 1, trapped : 1; }; unsigned char flags; }; };
extern const char *const op_names[OP_COUNT]; extern const unsigned char op_args[]; extern int vm_verbose;
void vm_init(vm_t *, const word *, size_t); int vm_run(vm_t *, unsigned long limit); int vm_check(const word *code, size_t n, char *why, size_t room); void vm_list(const word *code, size_t n, FILE *f);
#define VM_FAIL(v, ...) do { char b_[80]; snprintf(b_, sizeof b_, __VA_ARGS__); (v)->trapped = 1; if ((v)->trap) (v)->trap((v), b_, (v)->ctx); return -1; } while (0)
#endif
