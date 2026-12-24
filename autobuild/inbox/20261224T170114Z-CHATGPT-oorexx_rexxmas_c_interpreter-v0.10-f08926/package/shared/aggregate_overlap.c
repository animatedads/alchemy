#include <stdlib.h>
#include <string.h>
struct P{int x;int y;};int main(){struct P a;a.x=3;a.y=2;memcpy(&a,&a.x,sizeof(int));return 0;}
