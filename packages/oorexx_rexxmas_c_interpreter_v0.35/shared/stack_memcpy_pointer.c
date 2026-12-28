#include <string.h>
#include <stdlib.h>
int main(){int x=73; int *p=&x,*q; memcpy(&q,&p,sizeof(p)); return *q;}
