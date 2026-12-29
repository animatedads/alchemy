#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a,b;a.c=3;memcpy(&b,&a,sizeof(a));return b.x;}
