#include <stdlib.h>
#include <string.h>
struct P{int a[2][2];};int main(){struct P *p=malloc(sizeof(struct P));p->a[0][1]=5;p->a[1][0]=8;int r=p->a[0][1]+p->a[1][0];free(p);return r;}
