#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a,b;a.c=2;a.x=9;memcpy(&b,&a,sizeof(struct P));return b.c+b.x;}
