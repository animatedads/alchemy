#include <stdlib.h>
#include <string.h>
int main(){int x=7;int **p=malloc(sizeof(int*));int **q=malloc(sizeof(int*));*p=&x;memcpy(q,p,sizeof(int*));int r=**q;free(q);free(p);return r;}
