#ifndef WIRE_UTF8_H
#define WIRE_UTF8_H
#include <string_view>
namespace wire {
// Strict RFC 3629 scalar UTF-8, no embedded NUL at the ABI6 C-string boundary.
inline bool validUtf8(std::string_view s) {
    for (size_t i=0; i<s.size();) {
        const auto a=static_cast<unsigned char>(s[i++]);
        if (!a) return false;
        if (a<0x80) continue;
        unsigned n=0, lo=0x80, hi=0xbf;
        if (a>=0xc2 && a<=0xdf) n=1;
        else if (a>=0xe0 && a<=0xef) {
            n=2; if(a==0xe0)lo=0xa0; if(a==0xed)hi=0x9f;
        } else if(a>=0xf0 && a<=0xf4) {
            n=3; if(a==0xf0)lo=0x90; if(a==0xf4)hi=0x8f;
        } else return false;
        if(n>s.size()-i) return false;
        auto b=static_cast<unsigned char>(s[i++]);
        if(b<lo || b>hi) return false;
        for(unsigned j=1;j<n;++j) {
            b=static_cast<unsigned char>(s[i++]);
            if(b<0x80 || b>0xbf) return false;
        }
    }
    return true;
}
}
#endif
