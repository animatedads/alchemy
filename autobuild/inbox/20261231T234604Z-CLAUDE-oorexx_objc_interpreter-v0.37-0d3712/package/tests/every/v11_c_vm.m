#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
enum { PUSH, ADD, SUB, JNZ, DUP, PRINT, HALT, SWAP }; static int run(const int8_t *pc) { static const void *const ops[] = { [PUSH] = &&push, [ADD] = &&add, [SUB] = &&sub, [JNZ] = &&jnz, [DUP] = &&dup, [PRINT] = &&print, [HALT] = &&halt, [SWAP] = &&swap }; int st[16], *sp = st - 0, n = 0;
#define NEXT goto *ops[(int)*pc++]
 NEXT; push: *sp++ = *pc++; NEXT; add: --sp; sp[-1] += *sp; NEXT; sub: --sp; sp[-1] -= sp[0]; NEXT; dup: sp[0] = sp[-1]; sp++; NEXT; swap: { int t = sp[-1]; sp[-1] = sp[-2]; sp[-2] = t; } NEXT; print: printf("%d ", sp[-1]); n++; NEXT; jnz: if (*--sp) pc += *pc; else pc++; NEXT; halt: return n; }
int main(void) { int8_t p[] = { PUSH, 3, PRINT, PUSH, 1, SUB, DUP, JNZ, -7 + 1, HALT }; p[8] = -6; printf("= %d\n", run(p)); return 0; }
