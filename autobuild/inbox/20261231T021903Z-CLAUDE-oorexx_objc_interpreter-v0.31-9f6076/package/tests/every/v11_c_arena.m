#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
typedef struct { unsigned char *buf; size_t used, size; } Arena; static void *alloc(Arena *a, size_t n) { size_t at = (a->used + 7) & ~(size_t)7; if (at + n > a->size) return NULL; a->used = at + n; return a->buf + at; }
typedef struct Node { struct Node *l, *r; int key; char tag[4]; } Node; static Node *ins(Arena *a, Node *t, int k) { if (!t) { t = alloc(a, sizeof *t); *t = (Node){NULL, NULL, k, "n"}; t->tag[1] = '0' + k % 10; return t; } if (k < t->key) t->l = ins(a, t->l, k); else t->r = ins(a, t->r, k); return t; } static void walk(const Node *t) { if (t) { walk(t->l); printf("%d%s ", t->key, t->tag); walk(t->r); } }
int main(void) { Arena a = { malloc(512), 0, 512 }; Node *r = NULL; int k[] = {5, 2, 8, 1, 9, 3}; for (int i = 0; i < 6; i++) r = ins(&a, r, k[i]); walk(r); printf("%zu\n", a.used); char *s = alloc(&a, 6); strcpy(s, "arena"); puts(s); free(a.buf); return 0; }
