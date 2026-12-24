#include <stdlib.h>
int main() { char *p=calloc(3,1); int n=p[2]; free(p); return n; }
