#include <stdlib.h>
#include <string.h>
struct P{int a;int b;};int main(){struct P *p=malloc(sizeof(struct P));int *q=&p->a;int *r=q+1;int n=r-q;free(p);return n;}
