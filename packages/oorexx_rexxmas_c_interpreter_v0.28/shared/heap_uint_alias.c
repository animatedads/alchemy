#include <stdlib.h>
int main(){int *p=malloc(sizeof(int));*p=-1;unsigned int *q=(unsigned int*)p;int r=*q==4294967295U;free(p);return r;}
