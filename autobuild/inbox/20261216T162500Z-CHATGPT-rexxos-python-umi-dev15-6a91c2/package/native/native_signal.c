/* Architecture Tom Dyer. Single-activity synchronous signal ABI.
 * No asynchronous host signal channel; pending bits belong to this guest. */
#define _GNU_SOURCE
#include <signal.h>
#include <stdint.h>
#include <errno.h>
#include <string.h>
#include <stdlib.h>
static struct sigaction dispositions[65];
static uint64_t blocked,pending;
static uint64_t bits(const sigset_t*s){uint64_t b;memcpy(&b,s,sizeof b);return b;}
static void setbits(sigset_t*s,uint64_t b){memset(s,0,sizeof *s);memcpy(s,&b,sizeof b);}
static uint64_t bit(int s){return UINT64_C(1)<<(s-1);}
static int valid(int s){return s>0&&s<=64;}
int sigemptyset(sigset_t*s){setbits(s,0);return 0;}
int sigfillset(sigset_t*s){setbits(s,UINT64_MAX);return 0;}
int __libc_current_sigrtmin(void){return 34;}
int __libc_current_sigrtmax(void){return 64;}
int sigaction(int s,const struct sigaction*a,struct sigaction*o){
 if(!valid(s)||(a&&(s==SIGKILL||s==SIGSTOP))){errno=EINVAL;return -1;}
 if(a&&(a->sa_flags&SA_SIGINFO)){errno=ENOTSUP;return -1;}
 if(o)*o=dispositions[s];
 if(a)dispositions[s]=*a;
 return 0;
}
int raise(int s){
 if(!valid(s)){errno=EINVAL;return -1;}
 if(blocked&bit(s)){pending|=bit(s);return 0;}
 struct sigaction a=dispositions[s];
 if(a.sa_handler==SIG_IGN)return 0;
 if(a.sa_handler==SIG_DFL){
  if(s==SIGCHLD||s==SIGURG||s==SIGWINCH||s==SIGCONT)return 0;
  exit(128+s);
 }
 uint64_t old=blocked;
 blocked|=bits(&a.sa_mask);if(!(a.sa_flags&SA_NODEFER))blocked|=bit(s);
 if(a.sa_flags&SA_RESETHAND)memset(&dispositions[s],0,sizeof a);
 a.sa_handler(s);blocked=old;
 return 0;
}
int pthread_sigmask(int how,const sigset_t*s,sigset_t*old){
 if(old)setbits(old,blocked);
 if(!s)return 0;
 uint64_t b=bits(s)&~(bit(SIGKILL)|bit(SIGSTOP));
 switch(how){case SIG_BLOCK:blocked|=b;break;case SIG_UNBLOCK:blocked&=~b;break;case SIG_SETMASK:blocked=b;break;default:return EINVAL;}
 uint64_t ready=pending&~blocked;pending&=~ready;
 for(int i=1;i<=64;i++)if(ready&bit(i))raise(i);
 return 0;
}
char *strsignal(int s){
 switch(s){case SIGINT:return "Interrupt";case SIGTERM:return "Terminated";case SIGABRT:return "Aborted";case SIGSEGV:return "Segmentation fault";case SIGFPE:return "Floating point exception";case SIGPIPE:return "Broken pipe";case SIGALRM:return "Alarm clock";case SIGKILL:return "Killed";default:return "Guest signal";}
}
char *strerror(int e){
 switch(e){case 0:return "Success";case EPERM:return "Operation not permitted";case ENOENT:return "No such file or directory";case EINTR:return "Interrupted";case EIO:return "I/O error";case EBADF:return "Bad file descriptor";case EAGAIN:return "Resource unavailable";case ENOMEM:return "Out of memory";case EACCES:return "Permission denied";case EINVAL:return "Invalid argument";case ENOSPC:return "No space left";case ESPIPE:return "Illegal seek";case EROFS:return "Read-only filesystem";case ENOSYS:return "Function not implemented";case ENOTSUP:return "Operation not supported";case ERANGE:return "Result out of range";case EDOM:return "Domain error";case EOVERFLOW:return "Overflow";case ENOTTY:return "Not a terminal";case EDEADLK:return "Deadlock avoided";case ETIMEDOUT:return "Timed out";default:return "Unmapped guest error";}
}
