#include <stdlib.h>
int main(){int *p=calloc(2,4);if(!p)return -1;int r=p[0]+p[1];free(p);return r;}
