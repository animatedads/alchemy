#include "NativeStdio.hpp"
#include <stdio.h>
#include <stdarg.h>
#include <stdint.h>
#include <limits.h>
#include <stddef.h>
namespace {
constexpr int Limit=1048576, ConsoleLimit=16384;
umi::StdioSink sink=nullptr; void *sink_context=nullptr;
alignas(FILE) unsigned char out_token[sizeof(FILE)],err_token[sizeof(FILE)];
struct Writer {
    char *p; size_t cap; int count=0; bool ok=true;
    void ch(char c){if(count==Limit){ok=false;return;}if(cap && size_t(count)<cap-1)p[count]=c;++count;}
    void repeat(char c,int n){while(n-->0 && ok)ch(c);}
    void text(const char *s,int n){for(int i=0;i<n && ok;++i)ch(s[i]);}
    int finish(){if(cap)p[size_t(count)<cap?size_t(count):cap-1]=0;return ok?count:-1;}
};
int length(const char *s,int max=Limit){int n=0;while(n<max&&s[n])++n;return n;}
bool digit(char c){return c>='0'&&c<='9';}
int field(const char *&p,va_list &ap){if(*p=='*'){++p;return va_arg(ap,int);}int n=0;while(digit(*p)){if(n>(Limit-(*p-'0'))/10)return INT_MIN;n=n*10+(*p++-'0');}return n;}
int integer(char *out,uint64_t v,unsigned base,bool upper){char rev[64];int n=0;const char *alphabet=upper?"0123456789ABCDEF":"0123456789abcdef";do{rev[n++]=alphabet[v%base];v/=base;}while(v);for(int i=0;i<n;++i)out[i]=rev[n-1-i];return n;}
// Exact binary64 to decimal integer, then round once to significant decimal
// digits (nearest, ties even). No FP arithmetic, host locale, heap or libm.
// %g/%G supports precision 1..128, current interpreter requires <=18.
int general(char *out,uint64_t bits,int precision,bool upper,bool alt){
    unsigned e=unsigned((bits>>52)&2047);uint64_t m=bits&((uint64_t(1)<<52)-1);
    if(e==2047){const char *s=m?(upper?"NAN":"nan"):(upper?"INF":"inf");for(int i=0;i<3;++i)out[i]=s[i];return 3;}
    if(e)m|=uint64_t(1)<<52;
    int power=e?int(e)-1023-52:-1074, scale=power<0?-power:0;
    unsigned char d[1100];int n=0;do{d[n++]=m%10;m/=10;}while(m);
    if(n!=1||d[0])for(int j=0;j<(power<0?-power:power);++j){unsigned carry=0;for(int i=0;i<n;++i){unsigned v=d[i]*(power<0?5:2)+carry;d[i]=v%10;carry=v/10;}while(carry){d[n++]=carry%10;carry/=10;}}
    int exponent=(n==1&&d[0]==0)?0:n-1-scale;
    char sig[129];for(int i=0;i<precision;++i)sig[i]=i<n?char('0'+d[n-1-i]):'0';
    if(n>precision){int next=n-1-precision;bool round=d[next]>5;if(d[next]==5){round=(sig[precision-1]-'0')%2!=0;for(int i=0;i<next&&!round;++i)round=d[i]!=0;}if(round){int i=precision-1;while(i>=0&&sig[i]=='9')sig[i--]='0';if(i<0){sig[0]='1';++exponent;}else ++sig[i];}}
    int used=precision;if(!alt)while(used>1&&sig[used-1]=='0')--used;
    int k=0;
    if(exponent<-4||exponent>=precision){out[k++]=sig[0];if(used>1||alt)out[k++]='.';for(int i=1;i<used;++i)out[k++]=sig[i];out[k++]=upper?'E':'e';out[k++]=exponent<0?'-':'+';unsigned mag=exponent<0?-exponent:exponent;if(mag<10)out[k++]='0';k+=integer(out+k,mag,10,false);}
    else if(exponent<0){out[k++]='0';out[k++]='.';for(int i=-1;i>exponent;--i)out[k++]='0';for(int i=0;i<used;++i)out[k++]=sig[i];}
    else {int whole=exponent+1;for(int i=0;i<whole;++i)out[k++]=i<used?sig[i]:'0';if(whole<used||alt)out[k++]='.';for(int i=whole;i<used;++i)out[k++]=sig[i];}
    return k;
}
int format(char *buf,size_t cap,const char *fmt,va_list original){
    if((cap&&!buf)||!fmt)return -1;
    Writer w{buf,cap};va_list ap;va_copy(ap,original);
    while(*fmt&&w.ok){if(*fmt!='%'){w.ch(*fmt++);continue;}++fmt;if(*fmt=='%'){w.ch(*fmt++);continue;}
        bool left=false,zero=false,plus=false,space=false,alt=false;bool flags=true;
        while(flags)switch(*fmt){case '-':left=true;++fmt;break;case '0':zero=true;++fmt;break;case '+':plus=true;++fmt;break;case ' ':space=true;++fmt;break;case '#':alt=true;++fmt;break;default:flags=false;}
        int width=field(fmt,ap);if(width==INT_MIN){w.ok=false;break;}if(width<0){left=true;width=-width;}
        int prec=-1;if(*fmt=='.'){++fmt;prec=field(fmt,ap);if(prec==INT_MIN){w.ok=false;break;}if(prec<0)prec=-1;}
        if(width>Limit||prec>Limit){w.ok=false;break;}
        enum Len{Normal,H,HH,L,LL,Z,J,T};Len len=Normal;
        if(*fmt=='h'){++fmt;len=H;if(*fmt=='h'){++fmt;len=HH;}}else if(*fmt=='l'){++fmt;len=L;if(*fmt=='l'){++fmt;len=LL;}}else if(*fmt=='z'){++fmt;len=Z;}else if(*fmt=='j'){++fmt;len=J;}else if(*fmt=='t'){++fmt;len=T;}
        char c=*fmt;if(!c){w.ok=false;break;}++fmt;
        char tmp[160],prefix[3];int n=0,pn=0,padzero=0;const char *text=tmp;bool numeric=false;
        if(c=='s'&&len==Normal){text=va_arg(ap,const char*);if(!text)text="(null)";n=length(text,prec<0?Limit:prec);zero=false;}
        else if(c=='c'&&len==Normal){tmp[0]=char(va_arg(ap,int));n=1;zero=false;}
        else if(c=='g'||c=='G'){if((len!=Normal&&len!=L)||prec>128){w.ok=false;break;}double value=va_arg(ap,double);uint64_t bits;__builtin_memcpy(&bits,&value,8);if(bits>>63)prefix[pn++]='-';else if(plus)prefix[pn++]='+';else if(space)prefix[pn++]=' ';n=general(tmp,bits,prec<0?6:prec?prec:1,c=='G',alt);numeric=true;if(((bits>>52)&2047)==2047)zero=false;}
        else if(c=='d'||c=='i'||c=='u'||c=='x'||c=='X'||c=='o'||c=='p'){
            bool sign=c=='d'||c=='i';uint64_t v=0;numeric=true;
            if(c=='p'){if(len!=Normal){w.ok=false;break;}v=reinterpret_cast<uintptr_t>(va_arg(ap,void*));prefix[pn++]='0';prefix[pn++]='x';}
            else if(sign){int64_t x=0;switch(len){case Normal:x=va_arg(ap,int);break;case H:x=short(va_arg(ap,int));break;case HH:x=static_cast<signed char>(va_arg(ap,int));break;case L:x=va_arg(ap,long);break;case LL:x=va_arg(ap,long long);break;case Z:case T:x=va_arg(ap,ptrdiff_t);break;case J:x=va_arg(ap,intmax_t);break;}if(x<0){prefix[pn++]='-';v=uint64_t(0)-uint64_t(x);}else{v=uint64_t(x);if(plus)prefix[pn++]='+';else if(space)prefix[pn++]=' ';}}
            else {switch(len){case Normal:v=va_arg(ap,unsigned);break;case H:v=static_cast<unsigned short>(va_arg(ap,unsigned));break;case HH:v=static_cast<unsigned char>(va_arg(ap,unsigned));break;case L:v=va_arg(ap,unsigned long);break;case LL:v=va_arg(ap,unsigned long long);break;case Z:case T:v=va_arg(ap,size_t);break;case J:v=va_arg(ap,uintmax_t);break;}}
            unsigned base=c=='o'?8:(c=='x'||c=='X'||c=='p')?16:10;
            n=integer(tmp,v,base,c=='X');if(!v&&prec==0&&c!='p')n=0;
            if(alt&&base==16&&v&&c!='p'){prefix[pn++]='0';prefix[pn++]=c;}
            if(prec>n)padzero=prec-n;
            if(alt&&base==8&&(!n||(v&&padzero==0)))++padzero;
            if(prec>=0)zero=false;
        } else {w.ok=false;break;}
        int padding=width-pn-padzero-n;if(padding<0)padding=0;
        if(!left&&!(zero&&numeric))w.repeat(' ',padding);
        w.text(prefix,pn);if(!left&&zero&&numeric)w.repeat('0',padding);w.repeat('0',padzero);w.text(text,n);if(left)w.repeat(' ',padding);
    }
    va_end(ap);return w.finish();
}
int fd_for(FILE *f){return f==reinterpret_cast<FILE*>(out_token)?1:f==reinterpret_cast<FILE*>(err_token)?2:0;}
int console(FILE *f,const char *fmt,va_list ap){int fd=fd_for(f);if(!fd||!sink)return -1;char buf[ConsoleLimit+1];int n=format(buf,sizeof buf,fmt,ap);if(n<0||n>ConsoleLimit)return -1;return sink(sink_context,fd,buf,size_t(n))?n:-1;}
int hex(char c){return c>='0'&&c<='9'?c-'0':c>='a'&&c<='f'?c-'a'+10:c>='A'&&c<='F'?c-'A'+10:-1;}
}
namespace umi {bool bind_native_stdio(StdioSink fn,void *ctx){if(!fn||sink)return false;sink=fn;sink_context=ctx;return true;}}
extern "C" {
FILE *stdout=reinterpret_cast<FILE*>(out_token),*stderr=reinterpret_cast<FILE*>(err_token);
int snprintf(char *p,size_t n,const char *fmt,...) noexcept {va_list ap;va_start(ap,fmt);int r=format(p,n,fmt,ap);va_end(ap);return r;}
int vfprintf(FILE *f,const char *fmt,va_list ap){return console(f,fmt,ap);}
int vprintf(const char *fmt,va_list ap){return console(stdout,fmt,ap);}
int fprintf(FILE *f,const char *fmt,...){va_list ap;va_start(ap,fmt);int n=console(f,fmt,ap);va_end(ap);return n;}
int printf(const char *fmt,...){va_list ap;va_start(ap,fmt);int n=console(stdout,fmt,ap);va_end(ap);return n;}
size_t fwrite(const void *data,size_t size,size_t count,FILE *f){int fd=fd_for(f);if(!size||!count)return 0;if(!fd||!sink||!data||count>SIZE_MAX/size||size*count>ConsoleLimit)return 0;return sink(sink_context,fd,static_cast<const char*>(data),size*count)?count:0;}
int fflush(FILE *f){return (!f||fd_for(f))?0:EOF;}
// Only the two pointer conversion forms used by the interpreter. No %n,
// arbitrary format or host file scanning. Match scanf's partial conversion.
int __isoc23_sscanf(const char *s,const char *fmt,...){if(!s||!fmt)return 0;bool literal=fmt[0]=='0'&&fmt[1]=='x';if(literal)fmt+=2;if(fmt[0]!='%'||fmt[1]!='p'||fmt[2])return 0;if(literal){if(s[0]!='0'||s[1]!='x')return 0;s+=2;}while(*s==' '||*s=='\t'||*s=='\r'||*s=='\n'||*s=='\f'||*s=='\v')++s;if(s[0]=='0'&&(s[1]=='x'||s[1]=='X'))s+=2;if(hex(*s)<0)return *s?0:EOF;uintptr_t v=0;int h;while((h=hex(*s++))>=0){if(v>(UINTPTR_MAX-unsigned(h))/16)return 0;v=v*16+unsigned(h);}va_list ap;va_start(ap,fmt);void **p=va_arg(ap,void**);va_end(ap);if(!p)return 0;*p=reinterpret_cast<void*>(v);return 1;}
}
