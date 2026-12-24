#include <stdlib.h>
#include <string.h>
struct P{int *p;};int main(){int x=3;struct P a;a.p=&x;unsigned char *q=(unsigned char*)&a;q[0]=42;return *a.p;}
