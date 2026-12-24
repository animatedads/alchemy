#include <stdlib.h>
#include <string.h>
struct P{int a[2];int b;};int main(){struct P *p=malloc(sizeof(struct P));int src[2]={9,3};memcpy(p->a,src,sizeof(src));int r=p->a[0]-p->a[1];free(p);return r;}
