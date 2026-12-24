// Fixed C-locale text functions; no host locale or environment dependence.
#include <limits.h>
#include <errno.h>
extern "C" unsigned long strtoul(const char *,char **,int) noexcept;
extern "C" unsigned long __isoc23_strtoul(const char *,char **,int) noexcept;
extern "C" int isupper(int c) noexcept { return c>='A'&&c<='Z'; }
extern "C" int islower(int c) noexcept { return c>='a'&&c<='z'; }
extern "C" int isalpha(int c) noexcept { return isupper(c)||islower(c); }
extern "C" int isdigit(int c) noexcept { return c>='0'&&c<='9'; }
extern "C" int isalnum(int c) noexcept { return isalpha(c)||isdigit(c); }
extern "C" int iscntrl(int c) noexcept { return (c>=0&&c<32)||c==127; }
extern "C" int isprint(int c) noexcept { return c>=32&&c<=126; }
extern "C" int isgraph(int c) noexcept { return c>=33&&c<=126; }
extern "C" int ispunct(int c) noexcept { return isgraph(c)&&!isalnum(c); }
extern "C" int isspace(int c) noexcept { return c==' '||(c>=9&&c<=13); }
extern "C" int isxdigit(int c) noexcept { return isdigit(c)||(c>='a'&&c<='f')||(c>='A'&&c<='F'); }
extern "C" int toupper(int c) noexcept { return islower(c)?c-32:c; }
extern "C" int tolower(int c) noexcept { return isupper(c)?c+32:c; }
extern "C" int strcasecmp(const char *a,const char *b) noexcept {
    for(;;++a,++b){int x=tolower((unsigned char)*a),y=tolower((unsigned char)*b);if(x!=y||!x)return x-y;}
}
namespace {
long signed_parse(const char *s,char **end,int base,bool binary) noexcept {
    const char *start=s;
    if(end)*end=const_cast<char*>(start);
    if(base && (base<2||base>36)){errno=EINVAL;return 0;}
    while(isspace((unsigned char)*s))++s;
    bool neg=*s=='-';if(neg||*s=='+')++s;
    if(*s=='+'||*s=='-'||isspace((unsigned char)*s))return 0;
    int saved=errno;errno=0;char *stop=nullptr;
    unsigned long n=binary?__isoc23_strtoul(s,&stop,base):strtoul(s,&stop,base);
    int err=errno;errno=saved;
    if(stop==s)return 0;
    if(end)*end=stop;
    unsigned long max=static_cast<unsigned long>(LONG_MAX)+(neg?1UL:0UL);
    if(err==ERANGE||n>max){errno=ERANGE;return neg?LONG_MIN:LONG_MAX;}
    if(neg&&n==max)return LONG_MIN;
    return neg?-static_cast<long>(n):static_cast<long>(n);
}
}
extern "C" long strtol(const char *s,char **e,int b) noexcept {return signed_parse(s,e,b,false);}
extern "C" long __isoc23_strtol(const char *s,char **e,int b) noexcept {return signed_parse(s,e,b,true);}
extern "C" int atoi(const char *s) noexcept {return static_cast<int>(strtol(s,nullptr,10));}
