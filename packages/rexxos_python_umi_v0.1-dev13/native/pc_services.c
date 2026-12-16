/* Architecture Tom Dyer. Real PC hardware-backed time and entropy services.
 * PIT channel 2 calibrates the TSC; RTC supplies UTC epoch seconds. One vCPU,
 * no migration or TSC frequency change supported. RDRAND is capability-gated;
 * absent hardware entropy is an explicit failure, not a PRNG fallback. */
#define _GNU_SOURCE
#include "pc_services.h"
#ifdef PYUMI_GUEST_TIMER
#include "guest_timer.h"
#endif
#include <stdint.h>
#include <stddef.h>
#include <errno.h>
#include <time.h>
#include <sys/time.h>
#include <sys/random.h>
#include <limits.h>
#include <sys/types.h>

static void out8(uint16_t p,uint8_t v){__asm__ volatile("outb %0,%1"::"a"(v),"Nd"(p):"memory");}
static uint8_t in8(uint16_t p){uint8_t v;__asm__ volatile("inb %1,%0":"=a"(v):"Nd"(p):"memory");return v;}
static uint64_t tsc(void){uint32_t l,h;__asm__ volatile("lfence; rdtsc":"=a"(l),"=d"(h)::"memory");return ((uint64_t)h<<32)|l;}
static unsigned cpuid_feature(unsigned reg){unsigned a,b,c,d;__asm__ volatile("cpuid":"=a"(a),"=b"(b),"=c"(c),"=d"(d):"0"(1u),"2"(0u));return reg?c:d;}
static uint64_t hz,start,last;
static int64_t epoch;
static int rtc_valid;
static uint64_t calibrate(void) {
 uint8_t old=in8(0x61);
 out8(0x61,(uint8_t)(old&~3u));out8(0x43,0xb0); /* channel2, mode0, lobyte/hibyte */
 unsigned count=59659;out8(0x42,(uint8_t)count);out8(0x42,(uint8_t)(count>>8));
 uint64_t a=tsc();out8(0x61,(uint8_t)((old&~2u)|1u));
 unsigned tries=0;while(!(in8(0x61)&0x20u)&&++tries<10000000u)__asm__ volatile("pause");
 uint64_t b=tsc();out8(0x61,old);
 if(tries==10000000u||b<=a||b-a>UINT64_C(1000000000))return 0;
 uint64_t rate=(b-a)*UINT64_C(1193182)/count;
 return rate>=1000000&&rate<=UINT64_C(10000000000)?rate:0;
}
static uint8_t cmos(unsigned index){out8(0x70,(uint8_t)(0x80u|index));return in8(0x71);}
typedef struct {uint8_t sec,min,hour,day,month,year,century,mode;} rtc;
static int sample(rtc*p){
 unsigned i=0;while((cmos(0x0a)&0x80u)&&++i<1000000u)__asm__ volatile("pause");
 if(i==1000000u)return 0;
 *p=(rtc){cmos(0),cmos(2),cmos(4),cmos(7),cmos(8),cmos(9),cmos(0x32),cmos(0x0b)};
 return !(cmos(0x0a)&0x80u);
}
static unsigned bcd(unsigned x){return (x&15u)+10u*(x>>4);}
static int leap(int y){return y%4==0&&(y%100!=0||y%400==0);}
static int rtc_epoch(int64_t*out){
 rtc a,b;int same=0;
 for(unsigned i=0;i<16&&!same;i++){
  if(!sample(&a)||!sample(&b))continue;
  same=a.sec==b.sec&&a.min==b.min&&a.hour==b.hour&&a.day==b.day&&a.month==b.month&&a.year==b.year&&a.century==b.century&&a.mode==b.mode;
 }
 out8(0x70,0); /* restore NMI enable after access */
 if(!same)return 0;
 unsigned pm=a.hour&0x80u;a.hour&=0x7fu;
 if(!(a.mode&4u)){a.sec=bcd(a.sec);a.min=bcd(a.min);a.hour=bcd(a.hour);a.day=bcd(a.day);a.month=bcd(a.month);a.year=bcd(a.year);a.century=bcd(a.century);}
 if(!(a.mode&2u)){if(a.hour<1||a.hour>12)return 0;a.hour=(uint8_t)(a.hour%12+(pm?12:0));}
 int y=a.century*100+a.year; /* BIOS must supply valid century; no guessed epoch */
 if(y<1970||y>2399||a.month<1||a.month>12||a.hour>23||a.min>59||a.sec>59)return 0;
 static const unsigned mdays[]={31,28,31,30,31,30,31,31,30,31,30,31};
 unsigned maxday=mdays[a.month-1]+(a.month==2&&leap(y));
 if(!a.day||a.day>maxday)return 0;
 int64_t days=0;for(int i=1970;i<y;i++)days+=365+leap(i);
 for(unsigned i=1;i<a.month;i++)days+=mdays[i-1]+(i==2&&leap(y));
 days+=a.day-1;*out=days*86400+a.hour*3600+a.min*60+a.sec;return 1;
}
int pyumi_pc_clock_init(void){
 if(hz)return 0;
 if(!(cpuid_feature(0)&(1u<<4)))return 0;
 /* Scheduling pauses can lengthen a polling measurement. Select the
    lowest of six and require a second independent close measurement. */
 uint64_t a=UINT64_MAX,b=UINT64_MAX;
#ifdef PYUMI_GUEST_TIMER
 static const unsigned delay[]={10,50,200};
 for(unsigned attempt=0;attempt<4;attempt++){
#else
 for(unsigned attempt=0;attempt<1;attempt++){
#endif
  a=b=UINT64_MAX;
  for(unsigned i=0;i<6;i++){uint64_t v=calibrate();if(!v)continue;if(v<a){b=a;a=v;}else if(v<b)b=v;}
  if(b!=UINT64_MAX&&b-a<=a/20){
   rtc_valid=rtc_epoch(&epoch);start=last=tsc();hz=a;return 1;
  }
#ifdef PYUMI_GUEST_TIMER
  if(attempt<3){out8(0xe9,'r');pyumi_timer_delay(delay[attempt]);}
#endif
 }
 return 0;
}
static int fail(int e){errno=e;return -1;}
int clock_gettime(clockid_t c,struct timespec*p){
 if(!hz)return fail(ENODEV);
 if(c!=CLOCK_MONOTONIC&&c!=CLOCK_REALTIME)return fail(ENOTSUP);
 if(c==CLOCK_REALTIME&&!rtc_valid)return fail(ENODATA);
 uint64_t n=tsc();if(n<last)return fail(EIO);last=n;
 uint64_t d=n-start,s=d/hz,r=d%hz;
 if(s>(uint64_t)(INT64_MAX-epoch))return fail(EOVERFLOW);
 p->tv_sec=(time_t)s+(c==CLOCK_REALTIME?epoch:0);
 p->tv_nsec=(long)(r*UINT64_C(1000000000)/hz);return 0;
}
int clock_getres(clockid_t c,struct timespec*p){
 if(!hz)return fail(ENODEV);
 if(c!=CLOCK_MONOTONIC&&c!=CLOCK_REALTIME)return fail(ENOTSUP);
 if(c==CLOCK_REALTIME&&!rtc_valid)return fail(ENODATA);
 if(p){p->tv_sec=c==CLOCK_REALTIME?1:0;p->tv_nsec=c==CLOCK_REALTIME?0:(long)((UINT64_C(1000000000)+hz-1)/hz);}
 return 0;
}
int clock_nanosleep(clockid_t c,int flags,const struct timespec*t,struct timespec*r){
 (void)r;
 if((flags!=0&&flags!=TIMER_ABSTIME)||t->tv_nsec<0||t->tv_nsec>=1000000000L||t->tv_sec<0)return EINVAL;
 struct timespec now,deadline=*t;if(clock_gettime(c,&now))return errno;
 if(!flags){
  if(t->tv_sec>INT64_MAX-now.tv_sec-1)return EOVERFLOW;
  deadline.tv_sec+=now.tv_sec;deadline.tv_nsec+=now.tv_nsec;
  if(deadline.tv_nsec>=1000000000L){deadline.tv_sec++;deadline.tv_nsec-=1000000000L;}
 }
 /* No schedulable peer. Long sleeps stay bounded by parent generation lease. */
 while(now.tv_sec<deadline.tv_sec||(now.tv_sec==deadline.tv_sec&&now.tv_nsec<deadline.tv_nsec)){
  #ifdef PYUMI_GUEST_TIMER
  pyumi_timer_wait();
#else
  __asm__ volatile("pause");
#endif
  if(clock_gettime(c,&now))return errno;
 }
 return 0;
}
int gettimeofday(struct timeval*p,void*z){(void)z;struct timespec t;if(clock_gettime(CLOCK_REALTIME,&t))return -1;p->tv_sec=t.tv_sec;p->tv_usec=t.tv_nsec/1000;return 0;}
time_t time(time_t*p){struct timespec t;if(clock_gettime(CLOCK_REALTIME,&t))return (time_t)-1;if(p)*p=t.tv_sec;return t.tv_sec;}
int pyumi_pc_entropy_available(void){return !!(cpuid_feature(1)&(1u<<30));}
ssize_t getrandom(void*p,size_t n,unsigned flags){
 if(flags&~GRND_NONBLOCK)return fail(EINVAL);
 if(!n)return 0;
 if(n>(size_t)SSIZE_MAX)return fail(EINVAL);
 if(!pyumi_pc_entropy_available())return fail(ENOTSUP);
 unsigned char*d=p;size_t done=0;
 while(done<n){
  uint64_t v;unsigned char ok=0;
  for(unsigned retry=0;retry<10&&!ok;retry++)__asm__ volatile("rdrand %0; setc %1":"=r"(v),"=qm"(ok)::"cc");
  if(!ok){if(done)return (ssize_t)done;return fail((flags&GRND_NONBLOCK)?EAGAIN:EIO);}
  for(unsigned i=0;i<8&&done<n;i++,done++)d[done]=(unsigned char)(v>>(8*i));
 }
 return (ssize_t)done;
}
