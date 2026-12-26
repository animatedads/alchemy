#include <string.h>
#include <stdlib.h>
int main(){int x=32; unsigned char *p=(unsigned char*)&x; int *q=(int*)p; return *q;}
