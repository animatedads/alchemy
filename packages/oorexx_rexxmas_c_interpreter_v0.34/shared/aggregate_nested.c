#include <stdlib.h>
#include <string.h>
struct P{int a[2][2];char c;};int main(){struct P a,b;a.a[0][0]=1;a.a[0][1]=2;a.a[1][0]=3;a.a[1][1]=4;a.c=5;memcpy(&b,&a,sizeof(a));return b.a[1][0]+b.c;}
