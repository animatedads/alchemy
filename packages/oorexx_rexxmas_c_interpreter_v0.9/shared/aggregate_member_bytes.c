#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a;a.c=2;a.x=0;unsigned char *p=(unsigned char*)&a;p[4]=9;return a.c+a.x;}
