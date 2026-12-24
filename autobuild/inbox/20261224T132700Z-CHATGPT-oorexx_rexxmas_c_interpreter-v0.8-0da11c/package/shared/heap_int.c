#include <stdlib.h>
int main(){int *p=malloc(3*sizeof(int));p[0]=123456;p[1]=-3;p[2]=9;int r=(p[0]==123456)*10+(p[1]+p[2]);free(p);return r;}
