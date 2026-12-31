#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
struct P { int x, y; }; int area(struct P *p) { return p->x * p->y; } int total(const int *a, int n) { int s = 0; while (n--) s += *a++; return s; }
int main(void) { printf("%d\n", area(&(struct P){3, 4})); printf("%d\n", total((int[]){1, 2, 3, 4}, 4)); struct P *q = &(struct P){.y = 5, .x = 6}; q->x++; printf("%d %d\n", q->x, q->y);
 char *s = (char[]){"hello"}; s[0] = 'J'; puts(s); int *z = (int[5]){[2] = 9}; printf("%d %d\n", z[2], z[4]); printf("%d\n", (int){42}); printf("%zu\n", sizeof((int[]){1, 2, 3})); return 0; }
