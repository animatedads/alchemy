#include <stdlib.h>
int main(){int x=9;int **p=malloc(sizeof(int*));*p=&x;p=realloc(p,2*sizeof(int*));int r=**p;free(p);return r;}
