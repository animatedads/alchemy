#define _GNU_SOURCE
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <wchar.h>
#include <errno.h>
#include <math.h>
#include <string.h>
#include <limits.h>
#include <assert.h>
extern int *umi___errno_location(void);
#define NDECL(n,t) extern t umi_##n(const char*,char**,int);extern t host_##n(const char*,char**,int) __asm__(#n);
#define WDECL(n,t) extern t umi_##n(const wchar_t*,wchar_t**,int);extern t host_##n(const wchar_t*,wchar_t**,int) __asm__(#n);
NDECL(strtol,long) NDECL(strtoul,unsigned long)
NDECL(__isoc23_strtol,long) NDECL(__isoc23_strtoul,unsigned long)
WDECL(wcstol,long) WDECL(wcstoul,unsigned long)
WDECL(__isoc23_wcstol,long) WDECL(__isoc23_wcstoul,unsigned long)
#define FDECL(n) extern double umi_##n(double);
FDECL(floor) FDECL(ceil) FDECL(round) FDECL(trunc)
extern double umi_copysign(double,double),umi_modf(double,double*),umi_frexp(double,int*);
static unsigned long count;
static uint64_t rng=UINT64_C(0xab1234567890aa41);
static uint64_t next(void){rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;return rng;}
typedef union {double d;uint64_t u;} bits;
static uint64_t raw(double x){return ((bits){.d=x}).u;}
static int same(double a,double b){return raw(a)==raw(b);}
#define CHECK(c) do{if(!(c)){fprintf(stderr,"FAIL %s line %d case %lu\n",#c,__LINE__,count);exit(1);}}while(0)
#define NTEST(n,t) do{ char *a=(char*)s+80,*b=(char*)s+80; errno=91; t x=host_##n(s,&a,base);int ex=errno;*umi___errno_location()=91;t y=umi_##n(s,&b,base);int ey=*umi___errno_location();if(x!=y||a!=b||ex!=ey){fprintf(stderr,"%s input='%s' base=%d host=%lu native=%lu errno %d/%d end %td/%td\n",#n,s,base,(unsigned long)x,(unsigned long)y,ex,ey,a-s,b-s);exit(1);} count++;}while(0)
#define WTEST(n,t) do{ wchar_t *a=w+80,*b=w+80; errno=91;t x=host_##n(w,&a,base);int ex=errno;*umi___errno_location()=91;t y=umi_##n(w,&b,base);CHECK(x==y&&a==b&&ex==*umi___errno_location());count++;}while(0)
static void ints(const char *s,int base){
    wchar_t w[96];size_t len=strlen(s);assert(len<80);
    for(size_t i=0;i<=len;i++)w[i]=(unsigned char)s[i];
    NTEST(strtol,long);NTEST(strtoul,unsigned long);
    NTEST(__isoc23_strtol,long);NTEST(__isoc23_strtoul,unsigned long);
    WTEST(wcstol,long);WTEST(wcstoul,unsigned long);
    WTEST(__isoc23_wcstol,long);WTEST(__isoc23_wcstoul,unsigned long);
}
static void floats(uint64_t a,uint64_t b){
    double x=((bits){.u=a}).d,y=((bits){.u=b}).d;
    /* Signaling NaNs excluded: FP exception flags deliberately outside this profile. */
    if((a&UINT64_C(0x7ff0000000000000))==UINT64_C(0x7ff0000000000000)&&(a&UINT64_C(0x000fffffffffffff))&&!(a&UINT64_C(0x0008000000000000)))return;
    CHECK(same(floor(x),umi_floor(x)));CHECK(same(ceil(x),umi_ceil(x)));
    CHECK(same(round(x),umi_round(x)));CHECK(same(trunc(x),umi_trunc(x)));
    CHECK(same(copysign(x,y),umi_copysign(x,y)));
    double i,j;double f=modf(x,&i),g=umi_modf(x,&j);
    CHECK(same(f,g)&&same(i,j));
    int e=99,h=99;f=frexp(x,&e);g=umi_frexp(x,&h);CHECK(same(f,g)&&e==h);
    count+=7;
}
int main(void){
    const char *cases[]={""," ","+","-","0","00","08","09","0x","0X1","0xg","0b","0b2","0B1","-0b101","0b101020","-0x8000000000000000","9223372036854775807","9223372036854775808","-9223372036854775808","-9223372036854775809","18446744073709551615","18446744073709551616","-18446744073709551615","-18446744073709551616","  \t\r\n+42z","zzzzzzzzzzzzzzzzzzzzzzzzzzzz","\xff","\xc2\xa0" "42"};
    for(unsigned i=0;i<sizeof(cases)/sizeof(*cases);i++){char s[96];strcpy(s,cases[i]);for(int b=-1;b<=37;b++)ints(s,b);}
    for(unsigned k=0;k<50000;k++){
        char s[96];size_t n=0;
        if(k%3==0)s[n++]=' ';
        if(k%4==0)s[n++]='-';else if(k%5==0)s[n++]='+';
        if(k%6==0){s[n++]='0';s[n++]=(k%12==0?'x':'b');}
        unsigned length=next()%55, alphabet=2+next()%35;
        for(unsigned i=0;i<length;i++)s[n++]="0123456789abcdefghijklmnopqrstuvwxyz"[next()%alphabet];
        s[n]=0;ints(s,(int)(next()%39)-1);
    }
    printf("PASS %lu integer result/endptr/errno comparisons, C locale\n",count);count=0;
    for(unsigned i=0;i<64;i++){floats(UINT64_C(1)<<i,0);floats((UINT64_C(1)<<i)|UINT64_C(0x8000000000000000),UINT64_MAX);}
    const uint64_t edges[]={0,UINT64_C(0x8000000000000000),UINT64_C(0x000fffffffffffff),UINT64_C(0x0010000000000000),UINT64_C(0x3fdfffffffffffff),UINT64_C(0x3fe0000000000000),UINT64_C(0x3fe0000000000001),UINT64_C(0x3ff8000000000000),UINT64_C(0x432fffffffffffff),UINT64_C(0x4330000000000000),UINT64_C(0x7fefffffffffffff),UINT64_C(0x7ff0000000000000),UINT64_C(0x7ff800000000001a)};
    for(unsigned i=0;i<sizeof(edges)/sizeof(*edges);i++){floats(edges[i],0);floats(edges[i]|UINT64_C(0x8000000000000000),UINT64_MAX);}
    for(unsigned i=0;i<100000;i++)floats(next(),next());
    printf("PASS %lu binary64 exact-bit comparisons including signed zero, subnormals, infinity, quiet NaN\n",count);
    return 0;
}
