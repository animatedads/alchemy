#include <cstdint>
#include <cstdio>
#include <vector>
#include <string>
#include <array>
constexpr std::array<std::uint32_t,256> table(){ std::array<std::uint32_t,256> t{}; for(std::uint32_t i=0;i<256;++i){ std::uint32_t c=i; for(int k=0;k<8;++k) c=(c&1)?0xEDB88320u^(c>>1):c>>1; t[i]=c; } return t; }
std::uint32_t crc(const std::string& s){ static const auto t=table(); std::uint32_t c=~0u; for(unsigned char b:s) c=t[(c^b)&0xff]^(c>>8); return ~c; }
struct Rng{ std::uint64_t s; std::uint32_t next(){ s=s*6364136223846793005ULL+1442695040888963407ULL; auto x=static_cast<std::uint32_t>(((s>>18)^s)>>27); auto r=static_cast<int>(s>>59); return (x>>r)|(x<<((-r)&31)); } };
int main(){ std::printf("%08x %08X\n",crc("123456789"),crc("")); Rng r{42}; for(int i=0;i<4;++i) std::printf("%u ",r.next()); std::printf("\n"); std::int16_t h=static_cast<std::int16_t>(0xBEEF); std::printf("%d %u %lld\n",h,static_cast<std::uint16_t>(h),(long long)INT64_MIN); }
