#include <unistd.h>
#include <fcntl.h>
int main(void){int f=open("input",O_RDONLY);char b='Z';long n=read(f,&b,1);close(f);if(n<0)return b;return n==0?b:b+1;}
