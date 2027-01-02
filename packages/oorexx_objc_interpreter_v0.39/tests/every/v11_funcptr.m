#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
typedef int (*op)(int, int); static int add(int a, int b) { return a + b; } static int sub(int a, int b) { return a - b; } int (*pick(char c))(int, int) { return c == '+' ? add : sub; } typedef int binop(int, int); static binop mul; static int mul(int a, int b) { return a * b; }
struct Cmd { const char *name; op run; }; int apply(int f(int, int), int a, int b) { return f(a, b); } int cmp(const void *a, const void *b) { return *(const int *)a - *(const int *)b; }
int main(void) { op t[] = {add, &sub, mul}; for (int i = 0; i < 3; i++) printf("%d ", t[i](6, 3)); printf("\n%d %d\n", pick('+')(1, 2), (*pick('-'))(1, 2)); struct Cmd c[] = {{"add", add}, {"mul", mul}}; for (size_t i = 0; i < 2; i++) printf("%s %d\n", c[i].name, c[i].run(4, 5)); printf("%d\n", apply(mul, 3, 3)); int (*const cp)(int, int) = add; printf("%d %d\n", (**cp)(1, 1), cp == add); int a[] = {3, 1, 2}; int (*cc)(const void *, const void *) = cmp; qsort(a, 3, sizeof *a, cc); printf("%d%d%d\n", a[0], a[1], a[2]); int (*(*arr)[3])(int, int) = &t; printf("%d\n", (*arr)[1](9, 4)); return 0; }
