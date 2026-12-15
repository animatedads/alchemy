#include "rexx.h"
#include "SavedImage.hpp"
#include <cstdio>
#include <fstream>
#include <vector>
#include <string>
#include <cstring>
int main(int argc,char **argv) {
    if (argc != 2) return 2;
    std::ifstream image(argv[1],std::ios::binary|std::ios::ate);
    auto n=image.tellg(); if(n<=8 || n>64L*1024*1024) return 3;
    std::vector<char> bytes(static_cast<size_t>(n)); image.seekg(0);
    if(!image.read(bytes.data(),n)||!umi::bind_saved_image(bytes.data(),bytes.size())) return 4;
    // The interpreter's original object image is absent from its normal path.
    // This in-store program requires restored classes, parser and dispatch.
    std::string source="if .probe~new(21)~twice <> 42 then exit 10\n"
                       "if .array~of('a','b','c')~items <> 3 then exit 11\n"
                       "return '42'\n"
                       "::class probe\n::method init\n expose value\n use strict arg value\n"
                       "::method twice\n expose value\n return value * 2\n";
    RXSTRING instore[2]{}; MAKERXSTRING(instore[0],&source[0],source.size());
    RXSTRING result{}; short program_rc=-1;
    int rc=RexxStart(0,nullptr,"umi-memory-witness",instore,nullptr,RXFUNCTION,nullptr,&program_rc,&result);
    bool good=rc==0 && program_rc==42 && result.strptr && result.strlength==2 && std::memcmp(result.strptr,"42",2)==0;
    std::printf("HOSTED MEMORY RESTORE: RexxStart=%d program_rc=%d result=%.*s\n",rc,program_rc,result.strptr?int(result.strlength):0,result.strptr?result.strptr:"");
    if(result.strptr) RexxFreeMemory(result.strptr);
    if(instore[1].strptr) RexxFreeMemory(instore[1].strptr);
    if(!good) return 5;
    std::puts("PASS actual ooRexx object image restore from memory, class construction, method dispatch, arrays; hosted witness only");
    return 0;
}
