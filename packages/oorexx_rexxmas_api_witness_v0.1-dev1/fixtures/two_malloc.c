#include <stdlib.h>
int main(){int *a=malloc(4);if(!a)return -1;*a=6;int *b=malloc(4);if(!b){free(a);return -2;}*b=9;int r=*a+*b;free(a);free(b);return r;}
