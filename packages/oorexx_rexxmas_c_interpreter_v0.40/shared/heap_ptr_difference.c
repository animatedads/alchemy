#include <stdlib.h>
int main(){int *p=malloc(3*sizeof(int));int *q=p+3;int r=q-p;free(p);return r;}
