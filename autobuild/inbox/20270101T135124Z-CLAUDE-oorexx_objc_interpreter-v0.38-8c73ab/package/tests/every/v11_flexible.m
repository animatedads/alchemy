#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
struct Buf { size_t n; int data[]; }; int main(void) { struct Buf *b = malloc(sizeof *b + 4 * sizeof(int)); b->n = 4; for (size_t i = 0; i < b->n; i++) b->data[i] = (int)(i * i); int s = 0; for (size_t i = 0; i < b->n; i++) s += b->data[i]; printf("%zu %d\n", sizeof(struct Buf), s);
 b = realloc(b, sizeof *b + 6 * sizeof(int)); b->n = 6; b->data[5] = 50; printf("%d %d\n", b->data[3], b->data[5]); free(b); struct S { int len; char text[]; }; const char *t = "flexible"; struct S *x = malloc(sizeof(struct S) + strlen(t) + 1); x->len = (int)strlen(t); strcpy(x->text, t); printf("%d %s\n", x->len, x->text); free(x); return 0; }
