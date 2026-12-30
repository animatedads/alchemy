#include "SavedImage.hpp"
#include <cstdio>
#include <fstream>
#include <vector>
int main(int argc,char **argv) {
    if(umi::saved_image_selftest(10000)) return 1;
    if(argc==2) {
        std::ifstream f(argv[1],std::ios::binary|std::ios::ate);
        auto n=f.tellg(); if(n<=8 || n>64L*1024*1024) return 2;
        std::vector<uint8_t> data(static_cast<size_t>(n)); f.seekg(0);
        if(!f.read(reinterpret_cast<char*>(data.data()),n)) return 3;
        umi::SavedImageView v{}; if(!umi::bind_saved_image(data.data(),data.size())||!umi::get_saved_image(v)) return 4;
        std::vector<uint8_t> dest(v.body_size);
        if(!umi::copy_saved_image(v,dest.data(),dest.size())) return 5;
        for(size_t i=0;i<dest.size();++i) if(dest[i]!=data[i+8]) return 6;
        if(umi::bind_saved_image(data.data(),data.size())) return 7;
        std::printf("PASS supplied image framing/copy only: %zu file bytes, %zu object bytes\n",v.file_size,v.body_size);
    } else {
        static const uint8_t data[]={9,0,0,0,0,0,0,0,42};
        umi::SavedImageView v{};
        if(umi::get_saved_image(v)||umi::bind_saved_image(data,8)||!umi::bind_saved_image(data,sizeof data)||!umi::get_saved_image(v)||v.body[0]!=42||umi::bind_saved_image(data,sizeof data)) return 8;
    }
    std::puts("PASS 10000 saved-image framing and exact copy suites; no object restoration claimed");
}
