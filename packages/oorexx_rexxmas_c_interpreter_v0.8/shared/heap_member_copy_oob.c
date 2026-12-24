#include <stdlib.h>
#include <string.h>
struct P{int a[2];int b;};int main(){struct P *p=malloc(sizeof(struct P));int src[3]={9,3,7};memcpy(p->a,src,sizeof(src));return 0;}
