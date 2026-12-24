#include <stdlib.h>
int main(){unsigned int *p=malloc(sizeof(int));*p=0;unsigned char *q=(unsigned char*)p;q[1]=3;int r=*p==768;free(p);return r;}
