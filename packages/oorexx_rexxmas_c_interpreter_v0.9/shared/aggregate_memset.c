#include <stdlib.h>
#include <string.h>
struct P{char c;int x;};int main(){struct P a;memset(&a,0,sizeof(a));return a.c+a.x;}
