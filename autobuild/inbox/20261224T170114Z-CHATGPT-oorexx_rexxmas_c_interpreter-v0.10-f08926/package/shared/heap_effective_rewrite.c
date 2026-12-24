#include <stdlib.h>
int main(){int *p=malloc(8);*p=1;long *q=(long*)p;*q=12;int r=*q;free(p);return r;}
