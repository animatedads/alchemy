#include <stdlib.h>
int main() { char *p=malloc(2); free(p); free(p); return 0; }
