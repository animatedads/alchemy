/* Architecture Tom Dyer. Minimal guest-local resource namespace.
 * stdin is an empty source, stdout/stderr route to the BIOS diagnostic port.
 * No host file, process, environment, network, device or library access.
 * Only virtual root and frozen-ROM directories exist. */
#define _GNU_SOURCE
#include <sys/types.h>
#include <sys/time.h>
#include <sys/stat.h>
#include <sys/utsname.h>
#include <sys/times.h>
#include <unistd.h>
#include <fcntl.h>
#include <errno.h>
#include <dirent.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <limits.h>
static unsigned descriptors=7,cloexec;
static size_t log_left=262144;
static char *empty_env[]={0};
char **environ=empty_env;
static int err(int e){errno=e;return -1;}
static int valid(int fd){return fd>=0&&fd<3&&(descriptors&(1u<<fd));}
static int dirpath(const char*s){return !strcmp(s,"/")||!strcmp(s,"/umi-rom")||!strcmp(s,"/umi-rom/")||!strcmp(s,".");}
char *getenv(const char*n){(void)n;return 0;}
int setenv(const char*n,const char*v,int o){(void)n;(void)v;(void)o;return err(ENOTSUP);}
int unsetenv(const char*n){(void)n;return err(ENOTSUP);}
uid_t getuid(void){return 1;}uid_t geteuid(void){return 1;}gid_t getgid(void){return 1;}gid_t getegid(void){return 1;}
char *getcwd(char*p,size_t n){static const char cwd[]="/umi-rom";if(!p){if(n&&n<sizeof cwd){errno=ERANGE;return 0;}p=malloc(n?n:sizeof cwd);if(!p)return 0;n=n?n:sizeof cwd;}if(n<sizeof cwd){errno=ERANGE;return 0;}memcpy(p,cwd,sizeof cwd);return p;}
char *realpath(const char*p,char*out){if(!dirpath(p)){errno=ENOENT;return 0;}const char*s=!strcmp(p,"/")?"/":"/umi-rom";if(!out){out=malloc(strlen(s)+1);if(!out)return 0;}strcpy(out,s);return out;}
int access(const char*p,int mode){if(!dirpath(p))return err(ENOENT);return mode&W_OK?err(EACCES):0;}
int chdir(const char*p){return (!strcmp(p,"/umi-rom")||!strcmp(p,"/umi-rom/")||!strcmp(p,"."))?0:err(ENOTSUP);}
int chmod(const char*p,mode_t m){(void)p;(void)m;return err(EROFS);}
int mkdir(const char*p,mode_t m){(void)p;(void)m;return err(EROFS);}
int rmdir(const char*p){(void)p;return err(EROFS);}
int unlink(const char*p){(void)p;return err(EROFS);}
int rename(const char*a,const char*b){(void)a;(void)b;return err(EROFS);}
int truncate64(const char*p,off64_t n){(void)p;(void)n;return err(EROFS);}
int utimes(const char*p,const struct timeval t[2]){(void)p;(void)t;return err(EROFS);}
int open64(const char*p,int flags,...){(void)p;return err((flags&(O_WRONLY|O_RDWR|O_CREAT|O_TRUNC))?EROFS:ENOENT);}
int stat64(const char*p,struct stat64*s){if(!dirpath(p))return err(ENOENT);memset(s,0,sizeof *s);s->st_mode=S_IFDIR|0555;s->st_nlink=1;s->st_blksize=4096;s->st_ino=!strcmp(p,"/")?1:2;return 0;}
int lstat64(const char*p,struct stat64*s){return stat64(p,s);}
int fstat64(int fd,struct stat64*s){if(!valid(fd))return err(EBADF);memset(s,0,sizeof *s);s->st_mode=S_IFCHR|(fd?0222:0444);s->st_nlink=1;s->st_blksize=4096;s->st_ino=10+fd;return 0;}
DIR *opendir(const char*p){(void)p;errno=ENOTSUP;return 0;}
struct dirent64 *readdir64(DIR*d){(void)d;errno=EBADF;return 0;}
int closedir(DIR*d){(void)d;return err(EBADF);}
ssize_t readlink(const char*p,char*b,size_t n){(void)p;(void)b;(void)n;return err(ENOENT);}
int close(int fd){if(!valid(fd))return err(EBADF);descriptors&=~(1u<<fd);return 0;}
int dup2(int a,int b){if(!valid(a)||b<0)return err(EBADF);if(a==b)return b;return err(ENOTSUP);}
int pipe(int p[2]){(void)p;return err(ENOTSUP);}
int isatty(int f){errno=valid(f)?ENOTTY:EBADF;return 0;}
ssize_t read(int fd,void*p,size_t n){(void)p;(void)n;if(!valid(fd)||fd!=0)return err(EBADF);return 0;}
ssize_t write(int fd,const void*p,size_t n){
 if(!valid(fd)||fd==0)return err(EBADF);
 if(n&&!log_left)return err(ENOSPC);
 size_t z=n<log_left?n:log_left;const unsigned char*b=p;
 for(size_t i=0;i<z;i++)__asm__ volatile("outb %0,$0xe9"::"a"(b[i]));
 log_left-=z;return (ssize_t)z;
}
off64_t lseek64(int fd,off64_t x,int w){(void)x;(void)w;return err(valid(fd)?ESPIPE:EBADF);}
int ftruncate64(int fd,off64_t n){(void)n;return err(valid(fd)?EINVAL:EBADF);}
int ioctl(int fd,unsigned long req,...){(void)req;return err(valid(fd)?ENOTTY:EBADF);}
#include <stdarg.h>
int fcntl64(int fd,int cmd,...){
 if(!valid(fd))return err(EBADF);
 if(cmd==F_GETFD)return cloexec&(1u<<fd)?FD_CLOEXEC:0;
 if(cmd==F_SETFD){va_list ap;va_start(ap,cmd);int x=va_arg(ap,int);va_end(ap);if(x&~FD_CLOEXEC)return err(EINVAL);if(x&FD_CLOEXEC)cloexec|=1u<<fd;else cloexec&=~(1u<<fd);return 0;}
 if(cmd==F_GETFL)return fd?O_WRONLY:O_RDONLY;
 return err(ENOTSUP);
}
long sysconf(int name){
 switch(name){
  case _SC_CLK_TCK:return 100;
  case _SC_PAGESIZE:return 4096;
  case _SC_OPEN_MAX:return 3;
  case _SC_NPROCESSORS_CONF:case _SC_NPROCESSORS_ONLN:return 1;
  case _SC_THREAD_STACK_MIN:return 16384;
  default:return err(EINVAL);
 }
}
long __sysconf(int name){return sysconf(name);}
size_t confstr(int name,char*p,size_t n){(void)name;(void)p;(void)n;errno=EINVAL;return 0;}
clock_t times(struct tms*t){(void)t;return (clock_t)err(ENOTSUP);}
mode_t umask(mode_t m){static mode_t old=077;mode_t r=old;old=m&0777;return r;}
int uname(struct utsname*p){memset(p,0,sizeof *p);strcpy(p->sysname,"RexxOS");strcpy(p->nodename,"python-umi");strcpy(p->release,"0.1-dev10");strcpy(p->version,"native-commissioning");strcpy(p->machine,"x86_64");return 0;}
char *strncat(char*d,const char*s,size_t n){char*r=d+strlen(d);while(n--&&*s)*r++=*s++;*r=0;return d;}
