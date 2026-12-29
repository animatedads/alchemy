#include <stdlib.h>
#include <string.h>
struct P{int a;int b;};int main(){struct P *p=malloc(sizeof(struct P));p->b=9;int *q=&p->a;return q[1];}
