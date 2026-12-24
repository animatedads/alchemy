#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
int main(void){int f=open("input",O_RDONLY);char *b=malloc(2);read(f,b,4);free(b);close(f);return 0;}
