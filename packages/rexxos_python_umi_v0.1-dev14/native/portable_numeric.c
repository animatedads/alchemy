/* Architecture: Tom Dyer. RexxOS native LP64, C locale, binary64.
 * Single execution context errno. Do not attach this object to a threaded
 * runtime until errno ownership is supplied by its scheduler/TLS provider.
 * Floating operations implement values, not libc floating exception flags. */
#include <stdint.h>
#include <stddef.h>
#include <limits.h>
#include <wchar.h>
#include <errno.h>
#include <float.h>
_Static_assert(sizeof(long)==8 && sizeof(wchar_t)==4 && sizeof(double)==8 &&
               DBL_MANT_DIG==53 && DBL_MAX_EXP==1024, "LP64/binary64 required");
_Static_assert(ERANGE==34 && EINVAL==22,"target errno ABI");
static int guest_errno;
int *__errno_location(void){return &guest_errno;}

static unsigned unit(const void *s,size_t i,int wide){
    return wide?(unsigned)((const wchar_t*)s)[i]:((const unsigned char*)s)[i];
}
static int digit(unsigned c){
    if(c>='0'&&c<='9')return (int)(c-'0');
    if(c>='A'&&c<='Z')return (int)(c-'A'+10);
    if(c>='a'&&c<='z')return (int)(c-'a'+10);
    return 99;
}
static unsigned long parse(const void*s,size_t *end,int base,int wide,int binary,int sign){
    size_t i=0,start; unsigned c; int neg=0,overflow=0;
    if(base!=0&&(base<2||base>36)){guest_errno=EINVAL;return 0;}
    while((c=unit(s,i,wide))==' '||(c>=9&&c<=13))i++;
    if(c=='-'||c=='+'){neg=c=='-';i++;}
    if(unit(s,i,wide)=='0'){
        c=unit(s,i+1,wide);
        if((base==0||base==16)&&(c=='x'||c=='X')&&digit(unit(s,i+2,wide))<16){base=16;i+=2;}
        else if(binary&&(base==0||base==2)&&(c=='b'||c=='B')&&digit(unit(s,i+2,wide))<2){base=2;i+=2;}
        else if(!base)base=8;
    }
    if(!base)base=10;
    start=i;
    unsigned long v=0,limit=sign?(unsigned long)LONG_MAX+(unsigned)neg:ULONG_MAX;
    const unsigned long cutoff=limit/(unsigned)base;
    const unsigned rem=(unsigned)(limit%(unsigned)base);
    for(;;i++){
        int d=digit(unit(s,i,wide)); if(d>=base)break;
        if(v>cutoff||(v==cutoff&&(unsigned)d>rem))overflow=1;
        if(!overflow)v=v*(unsigned)base+(unsigned)d;
    }
    *end=i==start?0:i;
    if(i==start)return 0;
    if(overflow){guest_errno=ERANGE;return sign?(neg?(unsigned long)LONG_MIN:(unsigned long)LONG_MAX):ULONG_MAX;}
    return neg?0UL-v:v;
}
#define NARROW(name,type,binary,sign) \
type name(const char*s,char**e,int b){size_t n=SIZE_MAX;unsigned long v=parse(s,&n,b,0,binary,sign);if(e&&n!=SIZE_MAX)*e=(char*)s+n;return (type)v;}
#define WIDE(name,type,binary,sign) \
type name(const wchar_t*s,wchar_t**e,int b){size_t n=SIZE_MAX;unsigned long v=parse(s,&n,b,1,binary,sign);if(e&&n!=SIZE_MAX)*e=(wchar_t*)s+n;return (type)v;}
NARROW(strtol,long,0,1)
NARROW(strtoul,unsigned long,0,0)
NARROW(__isoc23_strtol,long,1,1)
NARROW(__isoc23_strtoul,unsigned long,1,0)
WIDE(wcstol,long,0,1)
WIDE(wcstoul,unsigned long,0,0)
WIDE(__isoc23_wcstol,long,1,1)
WIDE(__isoc23_wcstoul,unsigned long,1,0)

typedef union {double d;uint64_t u;} bits;
#define SIGN UINT64_C(0x8000000000000000)
#define EXP UINT64_C(0x7ff0000000000000)
#define FRAC UINT64_C(0x000fffffffffffff)
static double value(uint64_t u){return ((bits){.u=u}).d;}
static uint64_t raw(double d){return ((bits){.d=d}).u;}
static double quiet(uint64_t u){return value((u&FRAC)?u|UINT64_C(0x0008000000000000):u);}
double copysign(double x,double y){return value((raw(x)&~SIGN)|(raw(y)&SIGN));}
static double directed(double x,int mode){
    uint64_t u=raw(x),a=u&~SIGN; int e=(int)(a>>52)-1023;
    if(e>=52)return (a&EXP)==EXP?quiet(u):x;
    if(!a)return x;
    if(e<0){
        if(mode==1 && !(u&SIGN))return 1;
        if(mode==-1 && (u&SIGN))return -1;
        if(mode==2 && e==-1)return value((u&SIGN)|UINT64_C(0x3ff0000000000000));
        return value(u&SIGN);
    }
    uint64_t step=UINT64_C(1)<<(52-e), mask=step-1, rem=a&mask;
    if(!rem)return x;
    a&=~mask;
    if((mode==1&&!(u&SIGN))||(mode==-1&&(u&SIGN))||(mode==2&&rem>=step/2))a+=step;
    return value((u&SIGN)|a);
}
double floor(double x){return directed(x,-1);}
double ceil(double x){return directed(x,1);}
double trunc(double x){return directed(x,0);}
double round(double x){return directed(x,2);}
double modf(double x,double *ip){
    uint64_t u=raw(x);
    if((u&EXP)==EXP){*ip=quiet(u);return (u&FRAC)?*ip:value(u&SIGN);}
    *ip=trunc(x);
    if(x==*ip)return value(u&SIGN);
    return x-*ip; /* exact remainder by Sterbenz's lemma when integer part != 0 */
}
double frexp(double x,int *ep){
    uint64_t u=raw(x),a=u&~SIGN;
    *ep=0;
    if(!a||(a&EXP)==EXP)return quiet(u);
    unsigned biased=(unsigned)(a>>52);
    if(biased){*ep=(int)biased-1022;}
    else{
        int shift=0;while(!(a&(UINT64_C(1)<<52))){a<<=1;shift++;}
        *ep=-1021-shift;
    }
    return value((u&SIGN)|UINT64_C(0x3fe0000000000000)|(a&FRAC));
}
