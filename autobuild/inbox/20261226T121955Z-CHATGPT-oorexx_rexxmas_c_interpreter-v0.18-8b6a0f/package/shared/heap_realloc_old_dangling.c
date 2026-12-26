#include <stdlib.h>
int main(){int *p=malloc(sizeof(int));*p=2;int *q=realloc(p,8);return *p;}
