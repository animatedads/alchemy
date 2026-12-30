#include "SavedImage.hpp"
namespace umi {
unsigned saved_image_selftest(unsigned count) {
    uint8_t raw[1032]{},dst[1025]{};
    SavedImageView v{};
    for(unsigned k=0;k<count;++k) {
        size_t n=9+(k%1024);
        for(unsigned i=0;i<8;++i) raw[i]=uint8_t(uint64_t(n)>>(8*i));
        for(size_t i=8;i<n;++i) raw[i]=uint8_t(i+k);
        if(!inspect_saved_image(raw,n,v)||v.file_size!=n||v.body_size!=n-8||v.body!=raw+8) return 1;
        for(auto &b:dst) b=0xA5;
        if(copy_saved_image(v,dst,n-9)||dst[0]!=0xA5) return 2;
        if(!copy_saved_image(v,dst,n-8)||dst[n-8]!=0xA5) return 3;
        for(size_t i=0;i<n-8;++i) if(dst[i]!=raw[8+i]) return 4;
        if(inspect_saved_image(raw,n-1,v)||v.body||inspect_saved_image(raw,n+1,v)) return 5;
        raw[7]=255; if(inspect_saved_image(raw,n,v)||v.body) return 6;
        if(inspect_saved_image(nullptr,n,v)||inspect_saved_image(raw,8,v)||inspect_saved_image(raw,64UL*1024*1024+1,v)) return 7;
    }
    return 0;
}
}
