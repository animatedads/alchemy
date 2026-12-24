#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
int main(void){int fd[16];int i=0;for(;i<16;i++){fd[i]=open("input",O_RDONLY);if(fd[i]<0)break;}int extra=open("input",O_RDONLY);int r=extra<0?errno:0;if(extra>=0)close(extra);while(i>0){i--;close(fd[i]);}return r;}
