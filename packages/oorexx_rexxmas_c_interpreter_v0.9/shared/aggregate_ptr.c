#include <stdlib.h>
#include <string.h>
struct P{char c;int *p;};int main(){int x=39;struct P a,b;a.c=3;a.p=&x;memcpy(&b,&a,sizeof(a));return *b.p+b.c;}
