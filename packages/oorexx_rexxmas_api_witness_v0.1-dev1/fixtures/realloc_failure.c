#include <stdlib.h>
int main(){int *p=malloc(4);*p=39;int *q=realloc(p,8);if(!q){int r=*p;free(p);return r;}int r=*q+1;free(q);return r;}
