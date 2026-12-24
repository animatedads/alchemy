#include <sys/socket.h>
#include <netinet/in.h>
#include <poll.h>
#include <unistd.h>
#include <errno.h>
int main(void) {
  int s=socket(AF_INET,SOCK_STREAM,0);
  if(s<0)return -19;
  struct sockaddr_in a={0};a.sin_family=AF_INET;
  if(connect(s,(struct sockaddr*)&a,sizeof(a))<0){close(s);return -21;}
  struct pollfd p={s,POLLIN,0};
  int ready=poll(&p,1,50);
  if(ready<=0){close(s);return ready==0?-20:-22;}
  char q[3]={'P','I','N'};long off=0;
  while(off<3){long n=send(s,q+off,3-off,0);if(n<0&&errno==EINTR)continue;if(n<=0){close(s);return -23;}off+=n;}
  char b[5];off=0;
  while(off<5){long n=recv(s,b+off,5-off,0);if(n<0&&errno==EINTR)continue;if(n<=0){close(s);return -24;}off+=n;}
  close(s);return b[0]+b[4];
}
