#include <stddef.h>
#include <cstdio>
extern "C" void *umi_memcpy(void*,const void*,size_t);
extern "C" void *umi_memmove(void*,const void*,size_t);
extern "C" void *umi_memset(void*,int,size_t);
extern "C" int umi_memcmp(const void*,const void*,size_t);
#define CHECK(x) do { if(!(x)) { std::fprintf(stderr,"FAIL line %d\n",__LINE__); return 1; } } while(0)
int main(){
    unsigned char a[32]={},b[32]={};
    CHECK(umi_memset(a,0x1fe,32)==a); for(auto c:a) CHECK(c==0xfe);
    for(unsigned i=0;i<32;i++) a[i]=static_cast<unsigned char>(i);
    CHECK(umi_memcpy(b,a,32)==b); CHECK(!umi_memcmp(a,b,32));
    CHECK(umi_memmove(b+3,b,24)==b+3); for(unsigned i=0;i<24;i++) CHECK(b[i+3]==i);
    CHECK(umi_memmove(b,b+3,24)==b); for(unsigned i=0;i<24;i++) CHECK(b[i]==i);
    CHECK(umi_memcmp(a,b,24)==0); b[0]=255; CHECK(umi_memcmp(a,b,24)<0); CHECK(umi_memcmp(b,a,24)>0);
    CHECK(umi_memcmp(a,b,0)==0); CHECK(umi_memmove(b,b,32)==b);
    std::puts("PASS byte primitives: copy, fill, compare, overlapping moves, zero length");
}
