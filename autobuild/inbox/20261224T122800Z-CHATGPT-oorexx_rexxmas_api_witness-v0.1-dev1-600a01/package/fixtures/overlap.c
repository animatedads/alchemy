#include <stdlib.h>
#include <string.h>
int main(){char *p=calloc(8,1);memcpy(p+1,p,4);free(p);return 0;}
