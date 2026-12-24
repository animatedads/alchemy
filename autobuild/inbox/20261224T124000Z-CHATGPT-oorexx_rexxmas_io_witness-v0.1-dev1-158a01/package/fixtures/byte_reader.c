int open(char *path,int flags);
long read(int fd,char *dest,unsigned long count);
int close(int fd);
int main(){int f=open("input",0);if(f<0)return -1;char c;int sum=0;for(;;){long n=read(f,&c,1);if(n<0){close(f);return -5;}if(n==0)break;sum+=c;}close(f);return sum;}
