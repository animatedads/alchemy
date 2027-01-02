#include <stdlib.h>

struct item { int code; int qty; struct item *next; };

struct item *add(struct item *head, int code, int qty) {
  struct item *p = malloc(sizeof(struct item));
  p->code = code;
  p->qty = qty;
  p->next = head;
  return p;
}

int total(struct item *p) {
  int sum = 0;
  while (p != 0) {
    sum += p->qty;
    p = p->next;
  }
  return sum;
}

int main() {
  struct item *list = 0;
  list = add(list, 7, 3);
  list = add(list, 9, 5);
  int sum = total(list);
  while (list != 0) {
    struct item *next = list->next;
    free(list);
    list = next;
  }
  return sum;
}
