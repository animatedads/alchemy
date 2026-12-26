#include <stdlib.h>
int main() { char *p=malloc(2); p[0]=1; free(p); return p[0]; }
