#include <stdlib.h>
#include <string.h>
struct P{int a[2];};int main(){struct P *p=malloc(sizeof(struct P));p->a[0]=9;int *q=p->a;free(p);return *q;}
