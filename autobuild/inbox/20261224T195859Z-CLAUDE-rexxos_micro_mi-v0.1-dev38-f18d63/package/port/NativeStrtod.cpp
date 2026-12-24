// Fixed C locale, round-to-nearest/ties-to-even binary64 conversion.
// No host libc, floating arithmetic, heap allocation or ambient locale.
#include <stdint.h>
#include <stddef.h>
#include <errno.h>
#include <stdlib.h>
namespace {
constexpr int Limbs=192, Digits=1100;
constexpr int64_t ExpLimit=INT64_C(1)<<60;
struct Big {
    uint32_t a[Limbs]{}; int n=0;
    bool muladd(uint32_t m,uint32_t add) {
        uint64_t carry=add;
        for(int i=0;i<n;++i){carry+=uint64_t(a[i])*m;a[i]=uint32_t(carry);carry>>=32;}
        if(carry){if(n==Limbs)return false;a[n++]=uint32_t(carry);}return true;
    }
    int bits()const{return n?(n-1)*32+32-__builtin_clz(a[n-1]):0;}
    bool shift(int s){if(!n||!s)return true;int w=s/32,b=s%32;if(n+w+(b!=0)>Limbs)return false;
        if(b){uint32_t carry=0;for(int i=0;i<n;++i){uint64_t v=(uint64_t(a[i])<<b)|carry;a[i]=uint32_t(v);carry=uint32_t(v>>32);}if(carry)a[n++]=carry;}
        for(int i=n-1;i>=0;--i)a[i+w]=a[i];
        for(int i=0;i<w;++i)a[i]=0;
        n+=w;return true;
    }
    int cmp(const Big& b)const{if(n!=b.n)return n<b.n?-1:1;for(int i=n-1;i>=0;--i)if(a[i]!=b.a[i])return a[i]<b.a[i]?-1:1;return 0;}
    void sub(const Big& b){uint64_t borrow=0;for(int i=0;i<n;++i){uint64_t v=(i<b.n?b.a[i]:0)+borrow;uint64_t x=a[i];a[i]=uint32_t(x-v);borrow=x<v;}while(n&&!a[n-1])--n;}
};
int digit(char c){if(c>='0'&&c<='9')return c-'0';if(c>='a'&&c<='f')return c-'a'+10;if(c>='A'&&c<='F')return c-'A'+10;return -1;}
bool white(char c){return c==' '||(c>='\t'&&c<='\r');}
char lower(char c){return c>='A'&&c<='Z'?char(c+32):c;}
bool word(const char*p,const char*w){while(*w){if(lower(*p)!=*w)return false;++p;++w;}return true;}
int64_t sat(int64_t v){return v>ExpLimit?ExpLimit:v<-ExpLimit?-ExpLimit:v;}
int64_t exponent(const char*&p,char mark){if(lower(*p)!=mark)return 0;const char*q=p+1;bool neg=false;if(*q=='+'||*q=='-')neg=*q++=='-';if(*q<'0'||*q>'9')return 0;int64_t e=0;while(*q>='0'&&*q<='9'){e=e>ExpLimit/10?ExpLimit:sat(e*10+*q-'0');++q;}p=q;return neg?-e:e;}
double result(uint64_t bits){double v;__builtin_memcpy(&v,&bits,8);return v;}
double range(uint64_t sign,bool large){errno=ERANGE;return result(sign|(large?0x7ff0000000000000ull:0));}
// Exact N/D, with a positive discarded tail (if sticky). Retaining 1100
// significant digits exceeds the length of any binary64 rounding boundary
// in base 10 (or 16). A discarded tail can only change an exact tie.
double rounded(Big N,Big D,bool sticky,uint64_t sign){
    int e=N.bits()-D.bits();Big t;
    if(e>=0){t=D;if(!t.shift(e))__builtin_trap();if(N.cmp(t)<0)--e;}
    else{t=N;if(!t.shift(-e))__builtin_trap();if(t.cmp(D)<0)--e;}
    if(e>1023)return range(sign,true);
    if(e<-1075)return range(sign,false);
    int scale=e>=-1022?52-e:1074;
    if(scale>=0){if(!N.shift(scale))__builtin_trap();}else if(!D.shift(-scale))__builtin_trap();
    uint64_t q=0;int top=N.bits()-D.bits();
    for(int i=top;i>=0;--i){t=D;if(!t.shift(i))__builtin_trap();if(N.cmp(t)>=0){N.sub(t);q|=uint64_t(1)<<i;}}
    bool inexact=N.n||sticky;t=N;if(!t.shift(1))__builtin_trap();int cmp=t.cmp(D);
    if(cmp>0||(cmp==0&&(sticky||(q&1))))++q;
    if(e<-1022){if(inexact)errno=ERANGE;return result(sign|q);}
    if(q==(uint64_t(1)<<53)){q>>=1;if(++e>1023)return range(sign,true);}
    return result(sign|(uint64_t(e+1023)<<52)|(q&0xfffffffffffffull));
}
}
extern "C" double strtod(const char* s,char**end) noexcept {
    const char*p=s;while(white(*p))++p;uint64_t sign=0;if(*p=='+'||*p=='-'){if(*p++=='-')sign=uint64_t(1)<<63;}
    if(word(p,"inf")){p+=3;if(word(p,"inity"))p+=5;if(end)*end=const_cast<char*>(p);return result(sign|0x7ff0000000000000ull);}
    if(word(p,"nan")){p+=3;if(*p=='('){const char*q=p+1;while((*q>='0'&&*q<='9')||(*q>='a'&&*q<='z')||(*q>='A'&&*q<='Z')||*q=='_')++q;if(*q==')')p=q+1;}if(end)*end=const_cast<char*>(p);return result(sign|0x7ff8000000000000ull);}
    unsigned base=10;if(p[0]=='0'&&lower(p[1])=='x'){const char*q=p+2;if(*q=='.')++q;if(digit(*q)>=0){base=16;p+=2;}}
    Big N,D;D.muladd(1,1);bool dot=false,any=false,sticky=false;int kept=0;int64_t adjust=0;
    for(;;){if(*p=='.'&&!dot){dot=true;++p;continue;}int d=digit(*p);if(d<0||unsigned(d)>=base)break;any=true;++p;
        if(dot)adjust=sat(adjust-1);
        if(!kept&&!d)continue;
        if(kept<Digits){if(!N.muladd(base,unsigned(d)))__builtin_trap();++kept;}else{adjust=sat(adjust+1);sticky|=d!=0;}}
    if(!any){if(end)*end=const_cast<char*>(s);return 0.0;}
    int64_t exp=exponent(p,base==10?'e':'p');if(end)*end=const_cast<char*>(p);if(!N.n)return result(sign);
    if(base==10){exp+=adjust;int64_t mag=exp+kept-1;if(mag>309)return range(sign,true);if(mag<-325)return range(sign,false);
        if(exp>=0){for(int64_t i=0;i<exp;++i)if(!N.muladd(10,0))__builtin_trap();}
        else for(int64_t i=0;i<-exp;++i)if(!D.muladd(10,0))__builtin_trap();}
    else {exp+=4*adjust;int64_t mag=exp+N.bits()-1;if(mag>1023)return range(sign,true);if(mag<-1075)return range(sign,false);
        // Hex inputs need up to 4400 retained bits plus scaling headroom.
        if(exp>=0){if(!N.shift(int(exp)))__builtin_trap();}else if(!D.shift(int(-exp)))__builtin_trap();}
    return rounded(N,D,sticky,sign);
}
