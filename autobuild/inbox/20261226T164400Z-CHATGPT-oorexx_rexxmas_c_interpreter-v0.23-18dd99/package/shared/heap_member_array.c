#include <stdlib.h>
#include <string.h>
struct P{int a[2];int guard;};int main(){struct P *p=malloc(sizeof(struct P));p->a[0]=2;p->a[1]=3;p->guard=9;int r=p->a[0]+p->a[1]+p->guard;free(p);return r;}
