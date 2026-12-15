#include "image.h"
#include <fstream>
#include <vector>
#include <iterator>
#include <iostream>
int main(int argc,char **argv) {
    if(argc!=3) return 2;
    std::ifstream f(argv[1],std::ios::binary); if(!f) return 3;
    std::vector<uint8_t> p; char c;
    while(f.get(c)) { if(p.size()==1024*1024 || !c) return 4; p.push_back(uint8_t(c)); }
    if(!f.eof() || p.empty()) return 4;
    std::ofstream o(argv[2],std::ios::binary|std::ios::trunc); if(!o) return 5;
    o.write("UMIREX1\0",8);
    auto word=[&](uint32_t v){for(unsigned i=0;i<4;++i)o.put(char(v>>(i*8)));};
    word(uint32_t(p.size())); word(umi::crc32(p.data(),p.size()));
    o.write(reinterpret_cast<const char*>(p.data()),p.size()); o.close();
    return o?0:6;
}
