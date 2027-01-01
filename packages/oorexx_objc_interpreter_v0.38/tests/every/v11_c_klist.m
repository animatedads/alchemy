#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
#define container_of(p, T, m) ({ const typeof(((T *)0)->m) *_p = (p); (T *)((char *)_p - offsetof(T, m)); })
struct list { struct list *next, *prev; }; static void init(struct list *l) { l->next = l->prev = l; } static void add(struct list *n, struct list *h) { n->next = h->next; n->prev = h; h->next->prev = n; h->next = n; } static void del(struct list *n) { n->prev->next = n->next; n->next->prev = n->prev; }
#define each(pos, head) for (struct list *pos = (head)->next; pos != (head); pos = pos->next)
struct task { int pri; const char *name; struct list link; }; int main(void) { struct list q; init(&q); struct task t[] = { {3, "c"}, {1, "a"}, {2, "b"} }; for (int i = 0; i < 3; i++) add(&t[i].link, &q); each(p, &q) printf("%s ", container_of(p, struct task, link)->name); del(&t[1].link); int s = 0; each(p, &q) s += container_of(p, struct task, link)->pri; printf("%d\n", s); return 0; }
