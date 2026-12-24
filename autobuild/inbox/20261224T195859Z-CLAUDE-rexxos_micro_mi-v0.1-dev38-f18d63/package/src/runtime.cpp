#include <stddef.h>
// Explicit byte operations; compile -fno-builtin so compiler cannot recurse into them.
extern "C" void *memcpy(void *d,const void *s,size_t n) {
    auto a=static_cast<unsigned char*>(d); auto b=static_cast<const unsigned char*>(s);
    for(size_t i=0;i<n;i++) { a[i]=b[i]; } return d;
}
extern "C" void *memset(void *d,int v,size_t n) {
    auto a=static_cast<unsigned char*>(d); for(size_t i=0;i<n;i++) a[i]=static_cast<unsigned char>(v); return d;
}
extern "C" void *memmove(void *d,const void *s,size_t n) {
    auto a=static_cast<unsigned char*>(d); auto b=static_cast<const unsigned char*>(s);
    if(reinterpret_cast<__UINTPTR_TYPE__>(a)<reinterpret_cast<__UINTPTR_TYPE__>(b)) { for(size_t i=0;i<n;i++) a[i]=b[i]; }
    else { while(n) { --n; a[n]=b[n]; } } return d;
}
extern "C" int memcmp(const void *a,const void *b,size_t n) {
    auto x=static_cast<const unsigned char*>(a); auto y=static_cast<const unsigned char*>(b);
    for(size_t i=0;i<n;i++) { if(x[i]!=y[i]) return int(x[i])-int(y[i]); } return 0;
}
