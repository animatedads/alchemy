#include <stdlib.h>
int main() { char *p=malloc(2); p[2]=1; free(p); return 0; }
