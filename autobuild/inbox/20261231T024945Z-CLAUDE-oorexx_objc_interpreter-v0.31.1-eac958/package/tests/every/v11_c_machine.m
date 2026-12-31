#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
enum state { IDLE, RUN, DONE, NSTATE }; enum event { GO, TICK, STOP, NEVENT }; struct ctx { int ticks; enum state s; }; typedef enum state (*handler)(struct ctx *, int); static enum state go(struct ctx *c, int a) { c->ticks = a; return RUN; } static enum state tick(struct ctx *c, int a) { (void)a; return --c->ticks ? RUN : DONE; } static enum state stop(struct ctx *c, int a) { return c->ticks = 0, IDLE; } static enum state same(struct ctx *c, int a) { return c->s; }
static const handler T[NSTATE][NEVENT] = { [IDLE] = { [GO] = go, [TICK] = same, [STOP] = same }, [RUN] = { same, tick, stop }, [DONE] = { go, same, stop } }; static const char *const nm[] = { "idle", "run", "done" };
int main(void) { struct ctx c = {0}; const struct { enum event e; int a; } in[] = { {TICK}, {GO, 2}, {TICK}, {TICK}, {GO, 9}, {STOP} }; for (const typeof(in[0]) *p = in; p < in + sizeof in / sizeof *in; p++) { c.s = T[c.s][p->e](&c, p->a); printf("%s:%d ", nm[c.s], c.ticks); } printf("\n"); return 0; }
