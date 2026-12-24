#include <stdlib.h>
#include <string.h>
struct P{int a[2][2];};int main(){struct P *p=malloc(sizeof(struct P));p->a[1][0]=8;return p->a[0][2];}
