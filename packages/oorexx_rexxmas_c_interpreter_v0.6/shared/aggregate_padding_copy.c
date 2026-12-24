#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a,b;a.c=2;a.x=9;unsigned char *p=(unsigned char*)&a;p[1]=23;memcpy(&b,&a,sizeof(struct P));unsigned char *q=(unsigned char*)&b;return q[1];}
