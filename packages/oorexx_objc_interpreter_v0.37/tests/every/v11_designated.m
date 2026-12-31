#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
int main(void) { int a[] = {[1 ... 3] = 5, [6] = 1, 2}; printf("%zu:", sizeof a / sizeof *a); for (int i = 0; i < 8; i++) printf(" %d", a[i]); printf("\n");
 struct { int id; struct { int x, y; } p[3]; char name[8]; } s = { .p[1].y = 4, .p[2] = {7, 8}, .id = 1, .name = "abc" }; printf("%d %d %d %d %s\n", s.id, s.p[0].x, s.p[1].y, s.p[2].y, s.name);
 enum { A, B, C, N }; const char *names[N] = {[C] = "c", [A] = "a", [B] = "b"}; for (int i = 0; i < N; i++) printf("%s", names[i]); printf("\n"); int m[2][3] = {[1][2] = 5, [0] = {1, 2}}; printf("%d %d %d\n", m[1][2], m[0][1], m[0][2]);
 int u[2][2] = {1, 2, 3, 4}; printf("%d\n", u[1][0]); struct Q { int a[2]; int b; } q[2] = {1, 2, 3, 4, 5, 6}; printf("%d %d\n", q[0].b, q[1].a[1]); return 0; }
