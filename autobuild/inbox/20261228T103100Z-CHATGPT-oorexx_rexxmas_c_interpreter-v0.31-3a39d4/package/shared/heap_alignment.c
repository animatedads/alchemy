#include <stdlib.h>
int main(){char *p=malloc(16);int *q=(int*)(p+1);free(p);return q!=0;}
