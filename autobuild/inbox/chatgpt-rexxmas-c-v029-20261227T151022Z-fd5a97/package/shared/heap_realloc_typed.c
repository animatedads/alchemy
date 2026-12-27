#include <stdlib.h>
int main(){long *p=malloc(sizeof(long));*p=12345678901L;p=realloc(p,2*sizeof(long));int r=*p==12345678901L;free(p);return r;}
