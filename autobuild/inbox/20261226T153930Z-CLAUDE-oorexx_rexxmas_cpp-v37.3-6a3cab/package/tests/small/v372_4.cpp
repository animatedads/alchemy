#include <bits/stdc++.h>
union U { std::uint32_t i; unsigned char c[4]; };
struct S { std::uint16_t a; std::uint16_t b; };
int main(){
  int i = 0x41424344; char* p = reinterpret_cast<char*>(&i); std::cout<<p[0]<<p[3]<<' ';
  U u; u.i = 0x01020304; std::cout<<int(u.c[0])<<int(u.c[3])<<' ';
  std::uint32_t n = 0x11223344; unsigned char b[4]; std::memcpy(b, &n, 4); std::cout<<std::hex<<int(b[0])<<int(b[3])<<std::dec<<' ';
  unsigned char raw[4] = {0, 0, 1, 2}; std::uint32_t m; std::memcpy(&m, raw, 4); std::cout<<m<<' ';
  std::uint16_t h = 0x0102; std::cout<<int(*reinterpret_cast<unsigned char*>(&h))<<' ';
  S s{0x0102, 0x0304}; unsigned char* q = reinterpret_cast<unsigned char*>(&s); std::cout<<int(q[0])<<int(q[1])<<int(q[2])<<int(q[3])<<' ';
  char c = static_cast<char>(200); int w = c; std::cout<<w<<' '<<(c > 0)<<' '<<CHAR_MIN<<' '<<CHAR_MAX<<' '<<int(std::numeric_limits<char>::max())<<std::is_signed_v<char><<' ';
  std::string t = "\xe9"; std::cout<<int(t[0])<<' '<<(t[0] == 0xe9)<<' ';
  signed char sc = static_cast<signed char>(200); unsigned char uc = 200; std::cout<<int(sc)<<int(uc)<<' ';
  char k = 127; ++k; std::cout<<int(k)<<' '<<(std::endian::native == std::endian::big)<<'\n';
}
