#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
typedef enum { NUM, ADD, MUL, NEG } Kind; typedef struct Expr Expr; struct Expr { Kind kind; union { double num; struct { const Expr *l, *r; } bin; const Expr *arg; }; };
#define N(x) &(Expr){ .kind = NUM, .num = (x) }
#define B(k, a, ...) &(Expr){ .kind = (k), .bin = { (a), __VA_ARGS__ } }
static double ev(const Expr *e) { switch (e->kind) { case NUM: return e->num; case ADD: return ev(e->bin.l) + ev(e->bin.r); case MUL: return ev(e->bin.l) * ev(e->bin.r); case NEG: return -ev(e->arg); } return 0; } static void show(const Expr *e) { static const char ops[] = " +*"; if (e->kind == NUM) printf("%g", e->num); else if (e->kind == NEG) { printf("-"); show(e->arg); } else { printf("("); show(e->bin.l); printf("%c", ops[e->kind]); show(e->bin.r); printf(")"); } }
int main(void) { const Expr *e = B(ADD, N(2), B(MUL, N(3), &(Expr){ .kind = NEG, .arg = N(4) })); show(e); printf(" = %g\n", ev(e)); printf("%zu\n", sizeof(Expr)); return 0; }
