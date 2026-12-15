#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <errno.h>
#ifndef UMI_NATIVE_PROBE
#include <stdio.h>
#include <math.h>
extern "C" double umi_strtod(const char*,char**) noexcept;
#define PARSE umi_strtod
#else
#define PARSE strtod
extern "C" double strtod(const char*,char**) noexcept;
extern "C" int *__errno_location() noexcept {static int value;return &value;}
#endif
namespace {
uint64_t bits(double v){uint64_t b;__builtin_memcpy(&b,&v,8);return b;}
uint64_t digest=14695981039346656037ull,state=0x526578784f532d36ull;
uint64_t rng(){state^=state<<13;state^=state>>7;state^=state<<17;return state;}
void mix(uint64_t x){for(unsigned i=0;i<8;++i){digest^=x&255;digest*=1099511628211ull;x>>=8;}}
bool check(const char*s){char*e;errno=0;uint64_t b=bits(PARSE(s,&e));int err=errno;size_t n=e-s;
#ifndef UMI_NATIVE_PROBE
    char*r;errno=0;uint64_t ref=bits(strtod(s,&r));bool nan=(ref&0x7ff0000000000000ull)==0x7ff0000000000000ull&&(ref&0xfffffffffffffull);if((b!=ref&&!(nan&&(b&0x7ff8000000000000ull)==0x7ff8000000000000ull))||e!=r){fprintf(stderr,"mismatch %.80s got=%016llx reference=%016llx consumed=%zu/%zu errno=%d/%d\n",s,(unsigned long long)b,(unsigned long long)ref,n,size_t(r-s),err,errno);return false;}
#endif
    mix(b);mix(n);mix(err);return true;}
int run(){
#define C(x) do{if(!(x))return __LINE__%250+1;}while(0)
    const char *cases[]={"","  +","-0","0.0000",".5","1e+","1.e2x","  -2.5e-1!","0x","0x.1p-5","-0x1.fffffffffffffp1023","0x1p-1074","0x1p-1075","0x1.0000000000001p-1075","0x1.fffffffffffffp-1023","1.7976931348623157e308","1.7976931348623159e308","2.2250738585072014e-308","4.9406564584124654e-324","2.4703282292062327e-324","2.4703282292062328e-324","1.00000000000000011102230246251565404236316680908203125","1.00000000000000011102230246251565404236316680908203126","infinitY!","-nan(foo)","nan(","1e99999999999999999999999999","-1e-99999999999999999999999999"};
    for(auto s:cases)C(check(s));
    char s[1400];const char*alphabet="0123456789abcdef";
    for(unsigned i=0;i<12000;++i){char*p=s;bool hex=i%3==0;if(i%2)*p++='-';if(hex){*p++='0';*p++='x';}unsigned count=1+rng()%140;if(i%101==0)count=1250;unsigned dot=rng()%(count+1);for(unsigned j=0;j<count;++j){if(j==dot)*p++='.';*p++=alphabet[rng()%(hex?16:10)];}if(dot==count)*p++='.';*p++=hex?'p':'e';int exp=int(rng()%(hex?2600:800))-(hex?1400:430);if(exp<0){*p++='-';exp=-exp;}else *p++='+';char rev[8];int n=0;do{rev[n++]=char('0'+exp%10);exp/=10;}while(exp);while(n)*p++=rev[--n];*p++='!';*p=0;C(check(s));}
    // Long decimal tie followed by a nonzero digit beyond retained prefix.
    const char*t="1.00000000000000011102230246251565404236316680908203125";char*p=s;while(*t)*p++=*t++;while(p-s<1250)*p++='0';*p++='1';*p=0;C(check(s));C(bits(PARSE(s,nullptr))==0x3ff0000000000001ull);
    errno=0;C(bits(PARSE("0x1p-1074",nullptr))==1&&errno==0);errno=0;C(bits(PARSE("-1e-999",nullptr))==0x8000000000000000ull&&errno==ERANGE);
#ifdef UMI_NATIVE_PROBE
    C(digest==UMI_PARSE_HASH);
#else
    fprintf(stderr,"12000 generated decimal/hex comparisons + edge cases PASS; digest=%016llx\n",(unsigned long long)digest);
#endif
    return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run();}
#else
int main(){int r=run();if(r)fprintf(stderr,"failure %d\n",r);return r;}
#endif
