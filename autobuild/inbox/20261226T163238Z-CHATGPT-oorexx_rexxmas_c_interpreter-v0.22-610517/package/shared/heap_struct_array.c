#include <stdlib.h>
struct P{int x;int y;};int main(){struct P *p=malloc(2*sizeof(struct P));p[0].x=2;p[1].y=7;int r=p[0].x+p[1].y;free(p);return r;}
