#include <unistd.h>
#include <fcntl.h>
int main(void){int f=open("input",O_RDONLY);char c;long n=read(f,&c,1);close(f);return n==1?c:-1;}
