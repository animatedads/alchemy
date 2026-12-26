#include <stdlib.h>
int main(){int x=7;int **p=malloc(sizeof(int*));*p=&x;unsigned char *b=(unsigned char*)p;b[0]=b[0];int r=**p;free(p);return r;}
