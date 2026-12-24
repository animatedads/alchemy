#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a[2],b[2];a[0].c=1;a[0].x=2;a[1].c=3;a[1].x=4;memcpy(b,a,sizeof(a));return b[1].c+b[0].x;}
