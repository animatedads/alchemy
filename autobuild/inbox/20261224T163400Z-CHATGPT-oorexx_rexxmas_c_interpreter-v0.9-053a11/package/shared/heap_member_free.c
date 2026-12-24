#include <stdlib.h>
#include <string.h>
struct P{int a;int b;};int main(){struct P *p=malloc(sizeof(struct P)); free(&p->b);return 0;}
