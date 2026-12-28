#include <stdlib.h>
int main() { char *p=malloc(2); free(p+1); return 0; }
