#include "image.h"
#include <vector>
#include <fstream>
#include <iterator>
#include <cassert>
#include <cstdio>
int main(int argc,char **argv) {
    assert(argc==3); std::ifstream f(argv[1],std::ios::binary), s(argv[2],std::ios::binary);
    assert(f && s); std::vector<uint8_t> a((std::istreambuf_iterator<char>(f)),{}), source((std::istreambuf_iterator<char>(s)),{});
    umi::ImageView v{}; assert(umi::crc32(reinterpret_cast<const uint8_t*>("123456789"),9)==0xcbf43926u);
    assert(umi::open_image(a.data(),a.size(),v)); assert(v.size==source.size());
    for(size_t i=0;i<v.size;++i) assert(v.data[i]==source[i]);
    size_t n=0;
    for(size_t i=0;i<a.size();++i) {assert(!umi::open_image(a.data(),i,v)); assert(!v.data && !v.size); ++n;}
    for(size_t i=0;i<a.size();++i) for(unsigned bit=0;bit<8;++bit) {
        a[i]^=uint8_t(1u<<bit); assert(!umi::open_image(a.data(),a.size(),v)); assert(!v.data && !v.size); a[i]^=uint8_t(1u<<bit); ++n;
    }
    a.push_back(1); assert(!umi::open_image(a.data(),a.size(),v)); ++n;
    assert(!umi::open_image(nullptr,32,v)); ++n;
    printf("PASS image exact source, CRC vector and %zu malformed cases\n",n);
}
