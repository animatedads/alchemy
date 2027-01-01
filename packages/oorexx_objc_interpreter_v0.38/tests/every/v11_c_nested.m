#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
static const struct menu { const char *t; struct { int key; const char *act; } item[3]; const struct menu *sub; } edit = { "Edit", { {'c', "copy"}, {'v', "paste"} } }, mainm = { .t = "Main", .item = { [1] = {'e', "edit"}, [0].key = 'q', [0].act = "quit" }, .sub = &edit }; typedef int Row[3]; typedef Row Board[2]; static int sum(Board b) { int s = 0; for (Row *r = b; r < b + 2; r++) for (int *p = *r; p != *r + 3; p++) s += *p; return s; } static Row *pick(Board b, int i) { return &b[i]; }
int main(void) { for (const struct menu *m = &mainm; m; m = m->sub) { printf("%s:", m->t); for (int i = 0; m->item[i].key; i++) { printf(" %c=%s", m->item[i].key, m->item[i].act); if (i == 2) break; } printf("\n"); } Board b = {1, 2, 3, {4}}; printf("%d %d %zu\n", sum(b), (*pick(b, 1))[0], sizeof(Board)); int cube[2][2][2] = {{{1, 2}, {3}}, {{[1] = 9}}}; int t = 0; for (int i = 0; i < 8; i++) t = t * 3 + (&cube[0][0][0])[i]; printf("%d\n", t); char names[][5] = {"ab", {'x', 'y'}, "four"}; printf("%zu %s %s\n", sizeof names / sizeof *names, names[1], names[2]); return 0; }
