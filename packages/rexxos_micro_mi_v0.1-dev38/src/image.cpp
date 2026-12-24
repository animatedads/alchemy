#include "image.h"
namespace umi {
static uint32_t le32(const uint8_t *p) {
    return uint32_t(p[0]) | (uint32_t(p[1])<<8) | (uint32_t(p[2])<<16) | (uint32_t(p[3])<<24);
}
uint32_t crc32(const uint8_t *p, size_t n) {
    uint32_t c=0xffffffffu;
    for(size_t i=0;i<n;++i) {
        c^=p[i];
        for(unsigned k=0;k<8;++k) c=(c>>1)^((0u-(c&1u))&0xedb88320u);
    }
    return ~c;
}
bool open_image(const void *bytes,size_t size,ImageView &out) {
    out={nullptr,0};
    if(!bytes || size<16 || size>16+1024*1024) return false;
    auto p=static_cast<const uint8_t*>(bytes);
    const uint8_t magic[8]={'U','M','I','R','E','X','1',0};
    for(size_t i=0;i<8;++i) if(p[i]!=magic[i]) return false;
    uint32_t n=le32(p+8);
    if(!n || n!=size-16 || crc32(p+16,n)!=le32(p+12)) return false;
    for(size_t i=0;i<n;++i) if(p[16+i]==0) return false;
    out={p+16,n}; return true;
}
}
