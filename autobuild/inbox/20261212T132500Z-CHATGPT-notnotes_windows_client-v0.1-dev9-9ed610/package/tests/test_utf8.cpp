#include "wire_utf8.h"
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <string>
static void check(bool ok) { if(!ok) std::abort(); }
static std::string encode(uint32_t n) {
    std::string s;
    if(n<0x80) s+=static_cast<char>(n);
    else if(n<0x800) { s+=static_cast<char>(0xc0|(n>>6)); s+=static_cast<char>(0x80|(n&63)); }
    else if(n<0x10000) { s+=static_cast<char>(0xe0|(n>>12)); s+=static_cast<char>(0x80|((n>>6)&63)); s+=static_cast<char>(0x80|(n&63)); }
    else { s+=static_cast<char>(0xf0|(n>>18)); s+=static_cast<char>(0x80|((n>>12)&63)); s+=static_cast<char>(0x80|((n>>6)&63)); s+=static_cast<char>(0x80|(n&63)); }
    return s;
}
int main() {
    check(wire::validUtf8(""));
    for(uint32_t n=0;n<=0x110000;++n) {
        auto s=encode(n);
        check(wire::validUtf8(s)==(n!=0 && !(n>=0xd800 && n<=0xdfff) && n<=0x10ffff));
        if(s.size()>1) { s.pop_back(); check(!wire::validUtf8(s)); }
    }
    for(unsigned a=0;a<256;++a) for(unsigned b=0;b<256;++b) {
        std::string s{static_cast<char>(a),static_cast<char>(b)};
        bool expected=(a>0&&a<128&&b>0&&b<128)||(a>=0xc2&&a<=0xdf&&b>=0x80&&b<=0xbf);
        check(wire::validUtf8(s)==expected);
    }
    for(const auto* s:{"\xc0\x80","\xe0\x80\x80","\xf0\x80\x80\x80","\xf5\x80\x80\x80","\xe2\x28\xa1","\xed\xa0\x80"}) check(!wire::validUtf8(s));
    check(!wire::validUtf8(std::string("a\0b",3)));
    check(wire::validUtf8("hello | \xc2\xa3 \xf0\x9f\x98\x80"));
    std::cout<<"PASS all Unicode scalar boundaries, truncated scalars, all 65536 byte pairs and malformed UTF-8 cases\n";
}
