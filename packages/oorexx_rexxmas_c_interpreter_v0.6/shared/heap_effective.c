#include <stdlib.h>
int main(){int *p=malloc(8);p[0]=1;p[1]=2;long *q=(long*)p;return *q;}
