#include <stdlib.h>
#include <string.h>
struct P{int guard;int a[2];};int main(){struct P *p=malloc(sizeof(struct P));p->guard=9;return p->a[-1];}
