#include <stdlib.h>
#include <string.h>
int main(){long *p=malloc(sizeof(long));long *q=malloc(sizeof(long));*p=12345678901L;memcpy(q,p,sizeof(long));int r=*q==*p;free(q);free(p);return r;}
