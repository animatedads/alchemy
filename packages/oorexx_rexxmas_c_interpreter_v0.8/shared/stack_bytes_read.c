#include <string.h>
#include <stdlib.h>
int main(){int x=0x12345678; unsigned char *p=(unsigned char*)&x; return p[0]==0x78 && p[3]==0x12;}
