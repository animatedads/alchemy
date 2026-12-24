#include <stdlib.h>
#include <string.h>
struct P{int a[2];int b;};int main(){struct P x; x.a[0]=5;x.a[1]=7;x.b=3;struct P *p=malloc(sizeof(struct P));*p=x;struct P y=*p;free(p);return y.a[0]+y.a[1]+y.b;}
