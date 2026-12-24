#include <stdlib.h>
#include <string.h>
struct P{int x;int y;};int main(){struct P a;a.x=3;a.y=2;memmove(&a.y,&a,sizeof(int));return a.y;}
