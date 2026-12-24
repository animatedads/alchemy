#include <stdlib.h>
#include <string.h>
struct P{int a;int b;};int main(){struct P *p=malloc(sizeof(struct P));int *q=&p->a,*r;memcpy(&r,&q,sizeof(q));r[1]=2;return 0;}
