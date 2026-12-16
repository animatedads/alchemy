/* Native BIOS3 witness for one-activity synchronization and real PC services. */
#define _GNU_SOURCE
#include "pc_services.h"
#include <pthread.h>
#include <semaphore.h>
#include <time.h>
#include <sys/time.h>
#include <errno.h>
#include <sys/random.h>
#include <stdint.h>
#include <stddef.h>

static void mark(unsigned char c){__asm__ volatile("outb %0,$0xe9"::"a"(c));}
static void *never(void*p){return p;}
static uint64_t ns(struct timespec t){return (uint64_t)t.tv_sec*1000000000u+(unsigned long)t.tv_nsec;}
int text_selftest(void){
 if(!pyumi_pc_clock_init()){mark('C');return 0;}
 struct timespec a,b,r,d;
 struct timeval tv;
 if(clock_gettime(CLOCK_MONOTONIC,&a)||clock_getres(CLOCK_MONOTONIC,&r)||r.tv_nsec<1||r.tv_nsec>1000)return 0;
 if(clock_gettime(CLOCK_REALTIME,&b)||gettimeofday(&tv,0)||b.tv_sec<946684800||tv.tv_sec<b.tv_sec||tv.tv_sec>b.tv_sec+1){mark('W');return 0;}
 if(clock_gettime(CLOCK_PROCESS_CPUTIME_ID,&r)!=-1||errno!=ENOTSUP)return 0;
 unsigned char data[33]={0},other[33]={0};
 if(pyumi_pc_entropy_available()){
  if(getrandom(data,sizeof data,0)!=(long)sizeof data||getrandom(other,sizeof other,GRND_NONBLOCK)!=(long)sizeof other)return 0;
  unsigned diff=0;for(unsigned i=0;i<sizeof data;i++)diff|=data[i]^other[i];if(!diff)return 0;mark('R');
 }else{
  if(getrandom(data,sizeof data,0)!=-1||errno!=ENOTSUP)return 0;
  mark('N');
 }
 pthread_t tid=0;
 if(pthread_create(&tid,0,never,0)!=EAGAIN||tid!=0||pthread_self()!=1||pthread_join(pthread_self(),0)!=EDEADLK)return 0;
 for(unsigned i=0;i<1000;i++){
  pthread_mutex_t m;pthread_cond_t c;pthread_key_t k;sem_t s;
  if(pthread_mutex_init(&m,0)||pthread_mutex_lock(&m)||pthread_mutex_lock(&m)!=EDEADLK||pthread_mutex_destroy(&m)!=EBUSY)return 0;
  if(pthread_cond_init(&c,0)||pthread_cond_wait(&c,&m)!=EDEADLK||pthread_cond_signal(&c)||pthread_cond_destroy(&c)||pthread_mutex_unlock(&m)||pthread_mutex_unlock(&m)!=EPERM||pthread_mutex_destroy(&m))return 0;
  if(pthread_key_create(&k,0)||pthread_getspecific(k)||pthread_setspecific(k,(void*)(uintptr_t)(i+1))||pthread_getspecific(k)!=(void*)(uintptr_t)(i+1)||pthread_key_delete(k)||pthread_getspecific(k))return 0;
  if(sem_init(&s,0,1)||sem_wait(&s)||sem_trywait(&s)!=-1||errno!=EAGAIN||sem_wait(&s)!=-1||errno!=EDEADLK||sem_post(&s)||sem_trywait(&s)||sem_destroy(&s))return 0;
 }
 sem_t s;pthread_mutex_t m;pthread_cond_t c;pthread_condattr_t ca;
 if(sem_init(&s,0,0)||clock_gettime(CLOCK_MONOTONIC,&a))return 0;
 d=a;d.tv_nsec+=2000000;if(d.tv_nsec>=1000000000){d.tv_nsec-=1000000000;d.tv_sec++;}
 if(sem_clockwait(&s,CLOCK_MONOTONIC,&d)!=-1||errno!=ETIMEDOUT||clock_gettime(CLOCK_MONOTONIC,&b)||ns(b)<ns(d)||sem_destroy(&s))return 0;
 if(pthread_condattr_init(&ca)||pthread_condattr_setclock(&ca,CLOCK_MONOTONIC)||pthread_cond_init(&c,&ca)||pthread_mutex_init(&m,0)||pthread_mutex_lock(&m))return 0;
 if(pthread_cond_timedwait(&c,&m,&d)!=ETIMEDOUT||pthread_mutex_lock(&m)!=EDEADLK||pthread_mutex_unlock(&m)||pthread_cond_destroy(&c)||pthread_mutex_destroy(&m))return 0;
 return 1;
}
