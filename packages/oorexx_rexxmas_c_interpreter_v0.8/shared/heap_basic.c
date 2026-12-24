#include <stdlib.h>
int main() { char *p=malloc(4); p[0]=3; p[1]=5; int s=p[0]+p[1]; free(p); return s; }
