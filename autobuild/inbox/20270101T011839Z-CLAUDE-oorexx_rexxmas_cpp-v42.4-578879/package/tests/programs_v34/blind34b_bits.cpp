#include <iostream>
#include <cstdint>
#include <bit>
#include <limits>
#include <iomanip>
uint32_t rotl(uint32_t x, int k) { return (x << k) | (x >> (32 - k)); }
uint64_t xorshift(uint64_t& s) { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return s; }
int popcount(unsigned x) { int c = 0; for (; x; x &= x - 1) ++c; return c; }
struct Rgb { uint8_t r, g, b; uint32_t pack() const { return (uint32_t(r) << 16) | (uint32_t(g) << 8) | b; } static Rgb from(uint32_t v) { return {static_cast<uint8_t>(v >> 16), static_cast<uint8_t>((v >> 8) & 0xFF), static_cast<uint8_t>(v)}; } };
int main() { uint64_t s = 88172645463325252ULL; xorshift(s); std::cout << xorshift(s) << '\n'; std::cout << std::hex << rotl(0x80000001u, 4) << ' ' << Rgb{255, 128, 7}.pack() << std::dec << ' ' << int(Rgb::from(0x102030).g) << '\n'; std::cout << popcount(0xF0F0u) << ' ' << std::popcount(255u) << ' ' << std::countr_zero(8u) << ' ' << std::has_single_bit(64u) << ' ' << std::bit_ceil(100u) << '\n'; int8_t a = 127; a = static_cast<int8_t>(a + 1); short sh = -1; unsigned short us = sh; std::cout << int(a) << ' ' << us << ' ' << (us >> 4) << ' ' << (sh >> 4) << ' ' << (-8 >> 1) << ' ' << ~0u << ' ' << (5 & 3 | 8 ^ 2) << '\n'; std::cout << std::numeric_limits<int>::max() << ' ' << std::numeric_limits<uint8_t>::max() + 0 << ' ' << std::numeric_limits<long>::min() << ' ' << -7 / 2 << -7 % 3 << '\n'; float f = 0.1f; double d = 0.1; std::cout << (f == d) << ' ' << std::setprecision(10) << f << ' ' << d + 0.2 << ' ' << 1.0f / 3 << ' ' << 7 / 2 * 1.5 << '\n'; }
