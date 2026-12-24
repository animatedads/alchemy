#include <stdlib.h>
struct N{int n;struct N *next;};int main(){struct N *p=malloc(sizeof(struct N));struct N *q=malloc(sizeof(struct N));p->next=q;q->n=8;int r=p->next->n;free(q);free(p);return r;}
