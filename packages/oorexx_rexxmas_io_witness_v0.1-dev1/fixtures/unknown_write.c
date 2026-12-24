#include <unistd.h>
#include <fcntl.h>
int main(void){int f=open("output",O_WRONLY);char b[2];b[0]='A';write(f,b,2);close(f);return 0;}
