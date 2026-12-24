#include <stdlib.h>
int main(){int x=9;int **p=malloc(2*sizeof(int*));p[0]=&x;p[1]=0;int r=*p[0]+(p[1]==0);free(p);return r;}
