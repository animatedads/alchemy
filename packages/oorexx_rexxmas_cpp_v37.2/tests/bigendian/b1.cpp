#include <bits/stdc++.h>
struct M { char tag; std::int32_t n; std::int16_t h; double d; };
template<class T> void dump(const T& v){ unsigned char b[sizeof(T)]; std::memcpy(b, &v, sizeof(T)); for (unsigned char x : b) printf("%02x", x); printf("\n"); }
int main(){
  dump<std::int16_t>(-2); dump<std::uint32_t>(0xdeadbeef); dump<long long>(0x0102030405060708LL); dump<double>(1.5); dump<float>(-2.25f); dump<bool>(true); dump<char>('A');
  std::int32_t arr[3] = {1, 256, -1}; unsigned char ab[12]; std::memcpy(ab, arr, 12); for (unsigned char x : ab) printf("%02x", x); printf("\n");
  unsigned char raw[8] = {0x40, 0x09, 0x21, 0xfb, 0x54, 0x44, 0x2d, 0x18}; double d; std::memcpy(&d, raw, 8); printf("%.6g\n", d);
  unsigned char r2[8] = {0x18, 0x2d, 0x44, 0x54, 0xfb, 0x21, 0x09, 0x40}; std::memcpy(&d, r2, 8); printf("%.6g\n", d);
  std::uint64_t q = std::bit_cast<std::uint64_t>(2.0); printf("%llx\n", (unsigned long long)q);
  union { float f; std::uint32_t u; unsigned char c[4]; } u; u.u = 0x3f800000; printf("%02x%02x\n", u.c[0], u.c[3]);
  std::uint16_t a = 0x1234, b = 0x3412; printf("%d\n", std::memcmp(&a, &b, 2) < 0);
  std::uint32_t net = 0; unsigned char* p = reinterpret_cast<unsigned char*>(&net); for (int i = 0; i < 4; ++i) net = (net << 8) | (i + 1); printf("%d%d\n", p[0], p[3]);
  long long big = 1; printf("%d\n", *reinterpret_cast<char*>(&big));
  std::array<std::uint16_t, 2> pr{0x0a0b, 0x0c0d}; std::uint32_t w; std::memcpy(&w, pr.data(), 4); printf("%x\n", w);
}
