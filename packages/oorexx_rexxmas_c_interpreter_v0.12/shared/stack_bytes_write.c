#include <string.h>
#include <stdlib.h>
int main(){int x=0; unsigned char *p=(unsigned char*)&x; p[1]=2; return x;}
