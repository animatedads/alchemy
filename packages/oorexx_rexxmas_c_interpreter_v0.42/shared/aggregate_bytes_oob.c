#include <stdlib.h>
#include <string.h>
struct P{int x;int y;};int main(){struct P a;unsigned char *q=(unsigned char*)&a;q[sizeof(a)]=8;return 0;}
