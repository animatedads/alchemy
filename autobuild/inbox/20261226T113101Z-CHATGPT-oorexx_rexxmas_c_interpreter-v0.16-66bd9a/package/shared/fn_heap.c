#include <stdlib.h>
typedef int (*Op)(int);int a(int x){return x+1;}int main(){Op *f=malloc(sizeof(Op));*f=a;int r=(*f)(7);free(f);return r;}
