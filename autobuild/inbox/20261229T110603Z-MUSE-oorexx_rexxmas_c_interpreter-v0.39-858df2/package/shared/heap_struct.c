#include <stdlib.h>
struct P{char c;long x;};int main(){struct P *p=malloc(sizeof(struct P));p->c=3;p->x=9;int r=p->c+p->x;free(p);return r;}
