#include <stdlib.h>
#include <string.h>
struct P{int a;int b;};int main(){struct P *p=malloc(sizeof(struct P));void *q=&p->a;int *r=q;r[1]=1;return 0;}
