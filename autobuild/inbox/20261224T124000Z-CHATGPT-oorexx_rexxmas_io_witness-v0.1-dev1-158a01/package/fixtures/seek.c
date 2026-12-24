#include <unistd.h>
#include <fcntl.h>
int main(void){int f=open("input",O_RDONLY);if(f<0)return -1;if(lseek(f,3,SEEK_SET)!=3){close(f);return -2;}char b[2];long n=read(f,b,2);close(f);if(n!=2)return -3;return b[0]+b[1];}
