#include <stdlib.h>
int main(){int x=7;int **p=malloc(sizeof(int*));*p=&x;unsigned char *b=(unsigned char*)p;b[1]=255;return **p;}
