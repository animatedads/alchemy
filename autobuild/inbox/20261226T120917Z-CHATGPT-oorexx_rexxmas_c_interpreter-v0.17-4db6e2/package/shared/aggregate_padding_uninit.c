#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a;a.c=1;a.x=2;unsigned char *p=(unsigned char*)&a;return p[1];}
