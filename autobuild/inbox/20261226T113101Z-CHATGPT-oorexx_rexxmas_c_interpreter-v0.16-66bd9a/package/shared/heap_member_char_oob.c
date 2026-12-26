#include <stdlib.h>
#include <string.h>
struct P{int a;int b;};int main(){struct P *p=malloc(sizeof(struct P));unsigned char *q=(unsigned char*)&p->a;q[4]=1;return 0;}
