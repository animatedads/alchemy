#include <stdlib.h>
struct P{int x;int y;};int main(){struct P a; a.x=3;a.y=4;struct P *p=malloc(sizeof(struct P));*p=a;struct P b=*p;int r=b.x+b.y;free(p);return r;}
