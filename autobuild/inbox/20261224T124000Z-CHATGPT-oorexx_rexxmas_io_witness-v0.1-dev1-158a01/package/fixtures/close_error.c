#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
/* Tests this synthetic profile only: failed close leaves descriptor open. */
int main(void){int f=open("input",O_RDONLY);if(f<0)return -1;if(close(f)==0)return 0;int e=errno;close(f);return e;}
