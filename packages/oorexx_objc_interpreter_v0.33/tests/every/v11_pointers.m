#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
void setp(int **p, int *v) { *p = v; } int main(void) { int a = 1, b = 2, *p = &a, **pp = &p; **pp = 5; *pp = &b; printf("%d %d\n", a, *p); setp(&p, &a); printf("%d\n", *p); int m[3][4]; for (int i = 0; i < 12; i++) m[i / 4][i % 4] = i; int (*r)[4] = m + 1; printf("%d %d %d\n", (*r)[2], r[1][3], *(*(m + 2) + 1)); printf("%td\n", &m[2][1] - &m[2][0]); int *q = &m[0][0]; int s = 0; for (int i = 0; i < 12; i++) s += *q++; printf("%d\n", s); const char *names[] = {"x", "yy", NULL}; for (const char **n = names; *n; n++) printf("%s ", *n); printf("\n"); char s1[] = "abc", *e = s1 + 3; while (e > s1) putchar(*--e); putchar('\n'); int arr[5] = {1, 2, 3, 4, 5}; int *mid = arr + 2; printf("%d %d %d\n", mid[-1], *(mid + 1), 2[arr]); printf("%d\n", &arr[4] > &arr[1]); int *end = &arr[5]; printf("%td\n", end - arr); return 0; }
