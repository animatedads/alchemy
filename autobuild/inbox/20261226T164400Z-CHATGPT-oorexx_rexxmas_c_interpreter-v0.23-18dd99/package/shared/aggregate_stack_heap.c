#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a,b;a.c=2;a.x=8;struct P *p=malloc(sizeof(a));memcpy(p,&a,sizeof(a));memcpy(&b,p,sizeof(b));free(p);return b.c+b.x;}
