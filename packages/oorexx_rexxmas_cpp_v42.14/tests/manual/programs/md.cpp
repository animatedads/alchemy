#include <cstdint>
#include <iomanip>
#include <iostream>
#include <span>
#include <array>
#include <cstring>
#include <bit>
#include <string>
#include <sstream>
#include <vector>
class Md5{ std::array<std::uint32_t,4> h{0x67452301,0xefcdab89,0x98badcfe,0x10325476};
 static constexpr std::array<std::uint8_t,16> S{7,12,17,22,5,9,14,20,4,11,16,23,6,10,15,21};
 static std::uint32_t k(int i){ static const auto t=[]{ std::array<std::uint32_t,8> r{0xd76aa478,0xe8c7b756,0x242070db,0xc1bdceee,0xf57c0faf,0x4787c62a,0xa8304613,0xfd469501}; return r; }(); return t[i&7]+std::uint32_t(i)*0x9e3779b9u; }
public: void block(std::span<const std::uint8_t,64> b){ std::array<std::uint32_t,16> m; std::memcpy(m.data(),b.data(),64); auto [a,bb,c,d]=h; for(int i=0;i<64;++i){ std::uint32_t f; int g; switch(i/16){ case 0: f=(bb&c)|(~bb&d); g=i; break; case 1: f=(d&bb)|(~d&c); g=(5*i+1)%16; break; case 2: f=bb^c^d; g=(3*i+5)%16; break; default: f=c^(bb|~d); g=(7*i)%16; } f+=a+k(i)+m[g]; a=d; d=c; c=bb; bb+=std::rotl(f,S[i/16*4+i%4]); } h[0]+=a; h[1]+=bb; h[2]+=c; h[3]+=d; }
 std::string hash(std::string_view s){ std::vector<std::uint8_t> v(s.begin(),s.end()); std::uint64_t n=v.size()*8; v.push_back(0x80); while(v.size()%64!=56) v.push_back(0); for(int i=0;i<8;++i) v.push_back(std::uint8_t(n>>(8*i))); for(size_t i=0;i<v.size();i+=64) block(std::span<const std::uint8_t,64>(v.data()+i,64)); std::ostringstream o; o<<std::hex<<std::setfill('0'); for(auto x:h) for(int i=0;i<4;++i) o<<std::setw(2)<<((x>>(8*i))&0xff); return o.str(); } };
int main(){ std::cout<<Md5{}.hash("abc")<<'\n'<<Md5{}.hash(std::string(60,'x'))<<'\n'; }
