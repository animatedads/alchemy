#include <stdlib.h>
int main(){unsigned int *p=malloc(sizeof(int));*p=0x12345678U;unsigned char *q=(unsigned char*)p;int r=q[0]==0x78 && q[3]==0x12;free(p);return r;}
