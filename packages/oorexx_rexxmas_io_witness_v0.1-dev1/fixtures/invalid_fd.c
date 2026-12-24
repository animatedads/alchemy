#include <unistd.h>
#include <errno.h>
int main(void){char c=1;long n=read(99,&c,1);return n<0?errno:0;}
