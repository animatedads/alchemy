/* Architecture Tom Dyer. Single-activity POSIX thread ABI for native CPython.
 * No thread emulation by success stubs: creation fails, mutex/semaphore
 * ownership is maintained, impossible indefinite waits fail with EDEADLK.
 * Timed waits use the native clock; no host threads or host pthread library. */
#define _GNU_SOURCE
#include <pthread.h>
#include <semaphore.h>
#include <errno.h>
#include <stdint.h>
#include <limits.h>
#include <string.h>
#include <time.h>
#include <signal.h>
#include <unistd.h>

typedef struct {uint32_t magic,locked;} mutex_state;
typedef struct {uint32_t magic;int clock;} cond_state;
typedef struct {uint32_t magic,value;} sem_state;
typedef struct {uint32_t magic;size_t stacksize;} attr_state;
#define MUTEX UINT32_C(0x554d4d58)
#define COND UINT32_C(0x554d4344)
#define SEM UINT32_C(0x554d534d)
#define ATTR UINT32_C(0x554d4154)
_Static_assert(sizeof(pthread_mutex_t)>=sizeof(mutex_state),"mutex ABI");
_Static_assert(sizeof(pthread_cond_t)>=sizeof(cond_state),"condition ABI");
_Static_assert(sizeof(sem_t)>=sizeof(sem_state),"semaphore ABI");
_Static_assert(sizeof(pthread_attr_t)>=sizeof(attr_state),"attribute ABI");
_Static_assert(sizeof(pthread_condattr_t)>=sizeof(int),"condition attribute ABI");
static void store(void *p,size_t n,const void *v,size_t z){memset(p,0,n);memcpy(p,v,z);}
static mutex_state mutex_read(pthread_mutex_t *p){mutex_state s;memcpy(&s,p,sizeof s);if(!s.magic&&!s.locked)s.magic=MUTEX;return s;}
static cond_state cond_read(pthread_cond_t *p){cond_state s;memcpy(&s,p,sizeof s);if(!s.magic&&!s.clock){s.magic=COND;s.clock=CLOCK_REALTIME;}return s;}
static sem_state sem_read(sem_t *p){sem_state s;memcpy(&s,p,sizeof s);return s;}
static attr_state attr_read(pthread_attr_t *p){attr_state s;memcpy(&s,p,sizeof s);return s;}
static int sem_error(int err){errno=err;return -1;}

pthread_t pthread_self(void){return (pthread_t)1;}
int pthread_attr_init(pthread_attr_t*p){attr_state s={ATTR,0};store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_attr_destroy(pthread_attr_t*p){if(attr_read(p).magic!=ATTR)return EINVAL;memset(p,0,sizeof *p);return 0;}
int pthread_attr_setscope(pthread_attr_t*p,int scope){if(attr_read(p).magic!=ATTR)return EINVAL;return scope==PTHREAD_SCOPE_SYSTEM?0:ENOTSUP;}
int pthread_attr_setstacksize(pthread_attr_t*p,size_t n){attr_state s=attr_read(p);if(s.magic!=ATTR||n<16384)return EINVAL;s.stacksize=n;store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_create(pthread_t*p,const pthread_attr_t*a,void*(*fn)(void*),void*v){(void)p;(void)a;(void)fn;(void)v;return EAGAIN;}
int pthread_detach(pthread_t t){return t==pthread_self()?EINVAL:ESRCH;}
int pthread_join(pthread_t t,void **out){(void)out;return t==pthread_self()?EDEADLK:ESRCH;}
extern void _exit(int) __attribute__((noreturn));
void pthread_exit(void*v){(void)v;_exit(24);}
int pthread_getcpuclockid(pthread_t t,clockid_t*c){(void)c;return t==pthread_self()?ENOTSUP:ESRCH;}

#define KEYS 128u
typedef struct {void*value;void(*destructor)(void*);unsigned used;} key_state;
static key_state keys[KEYS];
int pthread_key_create(pthread_key_t*out,void(*destructor)(void*)){
 for(unsigned i=0;i<KEYS;i++)if(!keys[i].used){keys[i]=(key_state){0,destructor,1};*out=(pthread_key_t)i;return 0;}
 return EAGAIN;
}
int pthread_key_delete(pthread_key_t k){if(k>=KEYS||!keys[k].used)return EINVAL;keys[k]=(key_state){0};return 0;}
void *pthread_getspecific(pthread_key_t k){return k<KEYS&&keys[k].used?keys[k].value:0;}
int pthread_setspecific(pthread_key_t k,const void*v){if(k>=KEYS||!keys[k].used)return EINVAL;keys[k].value=(void*)v;return 0;}

int pthread_mutex_init(pthread_mutex_t*p,const pthread_mutexattr_t*a){if(a)return ENOTSUP;mutex_state s={MUTEX,0};store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_mutex_destroy(pthread_mutex_t*p){mutex_state s=mutex_read(p);if(s.magic!=MUTEX)return EINVAL;if(s.locked)return EBUSY;s.magic=~MUTEX;store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_mutex_lock(pthread_mutex_t*p){mutex_state s=mutex_read(p);if(s.magic!=MUTEX)return EINVAL;if(s.locked)return EDEADLK;s.locked=1;store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_mutex_unlock(pthread_mutex_t*p){mutex_state s=mutex_read(p);if(s.magic!=MUTEX)return EINVAL;if(!s.locked)return EPERM;s.locked=0;store(p,sizeof *p,&s,sizeof s);return 0;}

int pthread_condattr_init(pthread_condattr_t*p){int c=CLOCK_REALTIME;store(p,sizeof *p,&c,sizeof c);return 0;}
int pthread_condattr_setclock(pthread_condattr_t*p,clockid_t c){if(c!=CLOCK_REALTIME&&c!=CLOCK_MONOTONIC)return EINVAL;store(p,sizeof *p,&c,sizeof c);return 0;}
int pthread_cond_init(pthread_cond_t*p,const pthread_condattr_t*a){cond_state s={COND,CLOCK_REALTIME};if(a)memcpy(&s.clock,a,sizeof s.clock);if(s.clock!=CLOCK_REALTIME&&s.clock!=CLOCK_MONOTONIC)return EINVAL;store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_cond_destroy(pthread_cond_t*p){cond_state s=cond_read(p);if(s.magic!=COND)return EINVAL;s.magic=~COND;store(p,sizeof *p,&s,sizeof s);return 0;}
int pthread_cond_signal(pthread_cond_t*p){return cond_read(p).magic==COND?0:EINVAL;}
static int wait_until(clockid_t c,const struct timespec*t){
 if(t->tv_nsec<0||t->tv_nsec>=1000000000L)return EINVAL;
 int r=clock_nanosleep(c,TIMER_ABSTIME,t,0);return r?r:ETIMEDOUT;
}
int pthread_cond_timedwait(pthread_cond_t*p,pthread_mutex_t*m,const struct timespec*t){
 cond_state s=cond_read(p);mutex_state x=mutex_read(m);
 if(s.magic!=COND||x.magic!=MUTEX)return EINVAL;
 if(!x.locked)return EPERM;
 /* No other activity can signal. The current activity retains ownership
    on return, just as after a POSIX timed condition wait. */
 return wait_until(s.clock,t);
}
int pthread_cond_wait(pthread_cond_t*p,pthread_mutex_t*m){
 cond_state s=cond_read(p);mutex_state x=mutex_read(m);
 if(s.magic!=COND||x.magic!=MUTEX)return EINVAL;
 return x.locked?EDEADLK:EPERM;
}
int sem_init(sem_t*p,int shared,unsigned value){
 if(shared)return sem_error(ENOTSUP);
 if(value>SEM_VALUE_MAX)return sem_error(EINVAL);
 sem_state s={SEM,value};store(p,sizeof *p,&s,sizeof s);return 0;
}
int sem_destroy(sem_t*p){sem_state s=sem_read(p);if(s.magic!=SEM)return sem_error(EINVAL);memset(p,0,sizeof *p);return 0;}
int sem_post(sem_t*p){sem_state s=sem_read(p);if(s.magic!=SEM)return sem_error(EINVAL);if(s.value==SEM_VALUE_MAX)return sem_error(EOVERFLOW);s.value++;store(p,sizeof *p,&s,sizeof s);return 0;}
int sem_trywait(sem_t*p){sem_state s=sem_read(p);if(s.magic!=SEM)return sem_error(EINVAL);if(!s.value)return sem_error(EAGAIN);s.value--;store(p,sizeof *p,&s,sizeof s);return 0;}
int sem_wait(sem_t*p){if(!sem_trywait(p))return 0;if(errno==EAGAIN)return sem_error(EDEADLK);return -1;}
int sem_clockwait(sem_t*p,clockid_t c,const struct timespec*t){
 if(c!=CLOCK_REALTIME&&c!=CLOCK_MONOTONIC)return sem_error(EINVAL);
 if(!sem_trywait(p))return 0;
 if(errno!=EAGAIN)return -1;
 return sem_error(wait_until(c,t));
}
int sched_yield(void){return 0;} /* no eligible peer to schedule */
