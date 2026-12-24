#include <stdlib.h>
int main(){int *p=malloc(6);p[1]=2;free(p);return 0;}
