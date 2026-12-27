#include <stdlib.h>
int main(){int *p=malloc(4*sizeof(int));int ok=p<p+3 && p+4>p;free(p);return ok;}
