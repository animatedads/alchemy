#include <string.h>
#include <stdlib.h>
int main(){int x=123; int *p=malloc(sizeof(int)); memcpy(p,&x,sizeof(x));int y;memcpy(&y,p,sizeof(y));free(p);return y;}
