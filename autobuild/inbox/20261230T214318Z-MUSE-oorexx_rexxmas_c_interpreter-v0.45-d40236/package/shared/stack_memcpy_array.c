#include <string.h>
#include <stdlib.h>
int main(){int src[2]={3,9},dst[2]; memcpy(dst,src,sizeof(src));return dst[0]+dst[1];}
