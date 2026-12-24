#include <stdlib.h>
int main(){int *p=malloc(4);p[1]=7;free(p);return 0;}
