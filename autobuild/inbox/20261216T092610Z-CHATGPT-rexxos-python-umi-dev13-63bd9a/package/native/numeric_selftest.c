/* Freestanding witness, no libc. */
#include <stdint.h>
#include <limits.h>
#include <stddef.h>
#include <wchar.h>
extern int *__errno_location(void);
extern long __isoc23_strtol(const char*,char**,int);
extern unsigned long __isoc23_strtoul(const char*,char**,int),strtoul(const char*,char**,int);
extern long __isoc23_wcstol(const wchar_t*,wchar_t**,int);
extern double floor(double),ceil(double),round(double),trunc(double),copysign(double,double),frexp(double,int*),modf(double,double*);
extern const unsigned short **__ctype_b_loc(void);
extern const int **__ctype_tolower_loc(void),**__ctype_toupper_loc(void);
extern int estate_selftest(void);
typedef union {double d;uint64_t u;} bits;
static uint64_t raw(double d){return ((bits){.d=d}).u;}
int numeric_selftest(void){
    char *p; wchar_t *w;
    const unsigned short *cl=*__ctype_b_loc();
    const int *lo=*__ctype_tolower_loc(),*up=*__ctype_toupper_loc();
    if((cl['A']&0x0100)!=0x0100||(cl['0']&0x0800)!=0x0800||cl[255]||cl[-1]||lo['A']!='a'||up['z']!='Z'||lo[-1]!=-1||up[-2]!=254)return 0;
    for(unsigned k=0;k<1000;k++){
        *__errno_location()=0;
        if(__isoc23_strtol(" -0b101z",&p,0)!=-5||*p!='z'||*__errno_location())return 0;
        if(strtoul("0b101",&p,0)!=0||*p!='b')return 0;
        if(__isoc23_strtol("-9223372036854775808!",&p,10)!=LONG_MIN||*p!='!'||*__errno_location())return 0;
        if(__isoc23_strtol("92233720368547758080!",&p,10)!=LONG_MAX||*p!='!'||*__errno_location()!=34)return 0;
        *__errno_location()=0;
        if(__isoc23_strtoul("18446744073709551615",&p,10)!=ULONG_MAX||*p||*__errno_location())return 0;
        if(__isoc23_strtoul("18446744073709551616!",&p,10)!=ULONG_MAX||*p!='!'||*__errno_location()!=34)return 0;
        *__errno_location()=0;
        if(__isoc23_wcstol(L"  -0Xff!",&w,0)!=-255||*w!=L'!'||*__errno_location())return 0;
        const char invalid[]="0xg";
        if(__isoc23_strtol(invalid,&p,0)||p!=invalid+1)return 0;
        if(__isoc23_strtol(invalid,&p,1)||p!=invalid+1||*__errno_location()!=22)return 0;
        double x=(double)k+0.5,i;
        if(floor(x)!=k||ceil(x)!=k+1||round(x)!=k+1||trunc(-x)!=-(double)k||round(-x)!=-(double)(k+1))return 0;
        if(modf(-x,&i)!=-0.5||i!=-(double)k)return 0;
        if(raw(trunc(-0.25))!=UINT64_C(0x8000000000000000)||raw(copysign(0,-1))!=UINT64_C(0x8000000000000000))return 0;
        int e;
        double tiny=((bits){.u=UINT64_C(1)<<(k%52)}).d;
        if(frexp(tiny,&e)!=0.5||e!=-1073+(int)(k%52))return 0;
        if(frexp(8,&e)!=0.5||e!=4)return 0;
    }
    return estate_selftest();
}
