#include <stddef.h>
#include <stdint.h>
#include "heap.h"
extern "C" void *malloc(size_t);
extern "C" void *calloc(size_t,size_t);
extern "C" void *realloc(void*,size_t);
extern "C" void free(void*);
extern "C" size_t strlen(const char*);
extern "C" int strcmp(const char*,const char*);
extern "C" int strncmp(const char*,const char*,size_t);
extern "C" void *memchr(const void*,int,size_t);
extern "C" char *strchr(const char*,int);
extern "C" char *strcpy(char*,const char*);
extern "C" char *strncpy(char*,const char*,size_t);
extern "C" char *strncat(char*,const char*,size_t);
extern "C" char *strrchr(const char*,int);
extern "C" char *strstr(const char*,const char*);
extern "C" char *strdup(const char*);
namespace umi {
unsigned c_runtime_selftest(Heap &h) {
    const auto before=h.available();
    auto p=static_cast<unsigned char*>(malloc(31)); auto barrier=malloc(32);
    if(!p||!barrier) return 1;
    for(unsigned i=0;i<31;++i) p[i]=static_cast<unsigned char>(i+1);
    auto q=static_cast<unsigned char*>(realloc(p,513));
    if(!q||q==p) return 2;
    for(unsigned i=0;i<31;++i) if(q[i]!=i+1) return 3;
    if(realloc(q,SIZE_MAX)!=nullptr || q[30]!=31) return 4;
    if(realloc(q,0)!=nullptr) return 5;
    free(barrier); free(nullptr);
    auto z=static_cast<unsigned char*>(calloc(17,13)); if(!z) return 6;
    for(unsigned i=0;i<221;++i) if(z[i]) return 7;
    free(z);
    if(calloc(SIZE_MAX,2)||malloc(SIZE_MAX)) return 8;
    auto r=realloc(nullptr,16); if(!r) return 9; free(r);
    auto zero=malloc(0); if(!zero) return 10; free(zero);
    const char text[]={'a','b',char(0xff),'c',0};
    if(strlen(text)!=4 || strlen("")!=0 || strcmp(text,"abz")<=0 || strcmp("ab","abc")>=0 || strcmp("ab","ab")!=0) return 11;
    if(strncmp(text,"abz",2)!=0 || strncmp(text,"abz",3)<=0 || strncmp(text,"",0)!=0) return 12;
    if(memchr(text,0xff,4)!=text+2 || memchr(text,0,4)!=nullptr || memchr(text,0,5)!=text+4 || memchr(text,'a',0)) return 13;
    if(strchr(text,0xff)!=text+2 || strchr(text,0)!=text+4 || strchr(text,'z')) return 14;
    char dst[12]; for(auto &c:dst) c='!';
    if(strcpy(dst,"ab")!=dst || strcmp(dst,"ab") || dst[3]!='!') return 17;
    if(strncpy(dst,"x",4)!=dst || dst[0]!='x' || dst[1] || dst[2] || dst[3] || dst[4]!='!') return 18;
    if(strncpy(dst,"abcd",2)!=dst || dst[0]!='a'||dst[1]!='b'||dst[2]!=0) return 19;
    if(strncpy(dst,"z",0)!=dst || dst[0]!='a') return 20;
    if(strncat(dst,"cdef",2)!=dst || strcmp(dst,"abcd") || strncat(dst,"z",0)!=dst || strcmp(dst,"abcd")) return 21;
    const char repeats[]="ababcab";
    if(strrchr(repeats,'a')!=repeats+5 || strrchr(repeats,0)!=repeats+7 || strrchr(repeats,'z')) return 22;
    if(strstr(repeats,"abc")!=repeats+2 || strstr(repeats,"")!=repeats || strstr(repeats,"ababcaab") || strstr("","a")) return 23;
    auto dup=strdup(repeats); if(!dup || dup==repeats || strcmp(dup,repeats)) return 24;
    dup[0]='z'; if(repeats[0]!='a') return 25; free(dup);
    auto empty=strdup(""); if(!empty || *empty) return 26; free(empty);
    auto full=malloc(before); if(!full||malloc(1)||strdup("x")) return 15; free(full);
    return h.valid() && h.available()==before?0:16;
}
}
