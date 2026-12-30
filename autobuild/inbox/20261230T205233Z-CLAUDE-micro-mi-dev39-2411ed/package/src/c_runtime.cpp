#include <stddef.h>
#include "MemoryPort.hpp"
// Freestanding C ABI. No locale, process, time or stdio emulation.
extern "C" void *malloc(size_t n) { return umi::allocate_result(n); }
extern "C" void *calloc(size_t n,size_t s) { return umi::allocate_zeroed(n,s); }
extern "C" void *realloc(void *p,size_t n) { return umi::resize_memory(p,n); }
extern "C" void free(void *p) { if(!umi::release_memory(p)) __builtin_trap(); }
extern "C" size_t strlen(const char *s) { size_t n=0; while(s[n]) ++n; return n; }
extern "C" int strcmp(const char *a,const char *b) {
    auto x=reinterpret_cast<const unsigned char*>(a), y=reinterpret_cast<const unsigned char*>(b);
    while(*x && *x==*y) { ++x; ++y; } return int(*x)-int(*y);
}
extern "C" int strncmp(const char *a,const char *b,size_t n) {
    auto x=reinterpret_cast<const unsigned char*>(a), y=reinterpret_cast<const unsigned char*>(b);
    for(size_t i=0;i<n;++i) { if(x[i]!=y[i]) return int(x[i])-int(y[i]); if(!x[i]) return 0; } return 0;
}
extern "C" void *memchr(const void *p,int c,size_t n) {
    auto s=static_cast<const unsigned char*>(p); auto v=static_cast<unsigned char>(c);
    for(size_t i=0;i<n;++i) { if(s[i]==v) return const_cast<unsigned char*>(s+i); } return nullptr;
}
extern "C" char *strchr(const char *s,int c) {
    auto v=static_cast<unsigned char>(c);
    for(;;++s) { if(static_cast<unsigned char>(*s)==v) return const_cast<char*>(s); if(!*s) return nullptr; }
}
extern "C" char *strcpy(char *d,const char *s) {
    char *r=d; while((*d++=*s++)!=0) {} return r;
}
extern "C" char *strncpy(char *d,const char *s,size_t n) {
    size_t i=0; for(;i<n && s[i];++i) d[i]=s[i];
    for(;i<n;++i) { d[i]=0; } return d;
}
extern "C" char *strncat(char *d,const char *s,size_t n) {
    size_t i=strlen(d),j=0; for(;j<n && s[j];++j) d[i+j]=s[j]; d[i+j]=0; return d;
}
extern "C" char *strrchr(const char *s,int c) {
    auto v=static_cast<unsigned char>(c); const char *last=nullptr;
    for(;;++s) { if(static_cast<unsigned char>(*s)==v) last=s; if(!*s) return const_cast<char *>(last); }
}
extern "C" char *strstr(const char *s,const char *needle) {
    if(!*needle) return const_cast<char *>(s);
    for(;*s;++s) { size_t i=0; while(needle[i] && s[i] && needle[i]==s[i]) ++i;
        if(!needle[i]) return const_cast<char *>(s); }
    return nullptr;
}
extern "C" char *strdup(const char *s) {
    size_t n=strlen(s); if(n==static_cast<size_t>(-1)) return nullptr;
    auto p=static_cast<char *>(malloc(n+1)); if(p) strcpy(p,s); return p;
}
