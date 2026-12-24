#include <stdlib.h>
#include <string.h>
struct P{int a[2];int guard;};int main(){struct P *p=malloc(sizeof(struct P));p->guard=9;p->a[2]=1;return p->guard;}
