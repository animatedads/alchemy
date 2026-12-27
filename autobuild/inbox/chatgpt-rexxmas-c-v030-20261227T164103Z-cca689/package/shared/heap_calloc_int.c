#include <stdlib.h>
int main(){int *p=calloc(2,sizeof(int));int r=p[0]+p[1];free(p);return r;}
