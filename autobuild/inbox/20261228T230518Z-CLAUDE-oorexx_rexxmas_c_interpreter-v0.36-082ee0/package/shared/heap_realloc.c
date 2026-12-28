#include <stdlib.h>
int main() { char *p=malloc(2); p[0]=7; p=realloc(p,4); int n=p[0]; free(p); return n; }
