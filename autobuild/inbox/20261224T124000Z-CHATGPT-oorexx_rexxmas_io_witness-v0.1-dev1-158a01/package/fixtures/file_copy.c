#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
int main(void) {
  int a=open("input",O_RDONLY);
  if(a<0)return -10;
  int b=open("output",O_WRONLY|O_TRUNC);
  if(b<0){close(a);return -11;}
  char buf[4]; int total=0; int status=0;
  for (;;) {
    long n=read(a,buf,4);
    if(n<0){if(errno==EINTR)continue;status=-12;break;}
    if(n==0)break;
    long off=0;
    while(off<n) {
      long w=write(b,buf+off,n-off);
      if(w<0 && errno==EINTR)continue;
      if(w<0){status=-13;break;}
      if(w==0){status=-14;break;}
      off+=w; total+=w;
    }
    if(status)break;
  }
  close(a);close(b);
  return status?status:total;
}
