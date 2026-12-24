#include <stdlib.h>
int main(){int *p=malloc(4);*p=3;free(p);return *p;}
