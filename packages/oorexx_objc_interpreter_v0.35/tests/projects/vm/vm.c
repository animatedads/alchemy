#include "vm.h"
#include <string.h>
#define OP(n, a, s) [OP_##n] = #n,
const char *const op_names[OP_COUNT] = {
#include "ops.def"
};
#undef OP
#define OP(n, a, s) a,
const unsigned char op_args[] = {
#include "ops.def"
};
#undef OP
#define OP(n, a, s) s,
static const signed char effect[] = {
#include "ops.def"
};
#undef OP
int vm_verbose;
static int count;
void vm_init(vm_t *v, const word *c, size_t n) { memset(v, 0, sizeof *v); v->code = c; v->len = n; count++; }
#define NEED(n) do { if (v->sp - v->base < (n)) VM_FAIL(v, "%s needs %d", op_names[op], (int)(n)); } while (0)
#define BIN(expr) { NEED(2); word b = v->stack[--v->sp], a = v->stack[--v->sp]; v->stack[v->sp++] = (expr); (void)a; (void)b; break; }
int vm_run(vm_t *v, unsigned long limit)
{
    while (!v->halted) {
        if (++v->ticks > limit) VM_FAIL(v, "out of time at %d", v->pc);
        if (v->pc < 0 || (size_t)v->pc >= v->len) VM_FAIL(v, "pc %d", v->pc);
        enum op op = v->code[v->pc++]; word x = op < OP_COUNT && op_args[op] ? v->code[v->pc] : 0; v->pc += op_args[op];
        if (v->sp + effect[op] > VM_STACK) VM_FAIL(v, "stack full");
        switch (op) {
        case OP_PUSH: v->stack[v->sp++] = x; break;
        case OP_LOAD: v->stack[v->sp++] = v->stack[v->fp + x]; break;
        case OP_STORE: NEED(1); v->stack[v->fp + x] = v->stack[--v->sp]; break;
        case OP_ADD: BIN(a + b) case OP_SUB: BIN(a - b) case OP_MUL: BIN(a * b)
        case OP_DIV: NEED(2); if (!v->stack[v->sp - 1]) VM_FAIL(v, "division by zero"); BIN(a / b)
        case OP_LESS: BIN(a < b) case OP_EQUAL: BIN(a == b)
        case OP_JZ: NEED(1); if (v->stack[--v->sp]) break; /* fall through */
        case OP_JUMP: v->pc = x; break;
        case OP_PRINT: NEED(1); if (v->out) v->out(v->ctx, v->stack[v->sp - 1]); v->sp--; break;
        case OP_CALL: { int d = 0; while (d < 8 && v->frames[d].ret) d++; if (d == 8) VM_FAIL(v, "too deep"); v->frames[d] = (struct frame){ v->pc, v->fp }; v->fp = v->sp - v->code[v->pc - 1]; v->pc = x; break; }
        case OP_RET: { int d = 7; while (d >= 0 && !v->frames[d].ret) d--; if (d < 0) VM_FAIL(v, "ret outside"); word r = v->stack[v->sp - 1]; v->sp = v->fp; v->stack[v->sp++] = r; v->pc = v->frames[d].ret; v->fp = v->frames[d].base; memset(&v->frames[d], 0, sizeof v->frames[d]); break; }
        case OP_HALT: v->halted = 1; break;
        default: VM_FAIL(v, "op %d", op);
        }
    }
    return v->sp;
}
int vm_check(const word *c, size_t n, char *why, size_t room) { for (size_t i = 0; i < n; i += 1 + op_args[c[i]]) { if (c[i] < 0 || c[i] >= OP_COUNT) { snprintf(why, room, "bad op %d at %zu", c[i], i); return 0; } if (c[i] == OP_JUMP || c[i] == OP_JZ) if (c[i + 1] < 0 || (size_t)c[i + 1] >= n) { snprintf(why, room, "%s to %d", op_names[c[i]], c[i + 1]); return 0; } } return 1; }
void vm_list(const word *c, size_t n, FILE *f) { for (size_t i = 0; i < n;) { word op = c[i]; fprintf(f, "%3zu %-6s", i++, op_names[op]); for (int k = 0; k < op_args[op]; k++) fprintf(f, " %d", c[i++]); fputc('\n', f); } }
