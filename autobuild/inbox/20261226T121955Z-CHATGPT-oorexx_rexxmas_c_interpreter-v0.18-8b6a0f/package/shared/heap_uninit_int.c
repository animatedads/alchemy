#include <stdlib.h>
int main(){int *p=malloc(sizeof(int));unsigned char *q=(unsigned char*)p;q[0]=1;return *p;}
