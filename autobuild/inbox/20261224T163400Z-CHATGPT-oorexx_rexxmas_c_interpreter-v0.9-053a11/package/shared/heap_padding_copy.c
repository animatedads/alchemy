#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P *a=malloc(sizeof(struct P)),*b=malloc(sizeof(struct P));a->c=2;a->x=9;memcpy(b,a,sizeof(struct P));int r=b->c+b->x;free(a);free(b);return r;}
