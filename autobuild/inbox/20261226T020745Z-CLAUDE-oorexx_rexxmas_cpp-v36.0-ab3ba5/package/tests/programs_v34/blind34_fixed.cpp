#include <iostream>
#include <array>
#include <cstdint>
#include <iomanip>
uint32_t crc32(const std::string& s) {
  uint32_t crc = 0xFFFFFFFFu;
  for (unsigned char ch : s) { crc ^= ch; for (int k = 0; k < 8; ++k) crc = (crc >> 1) ^ (0xEDB88320u & (0u - (crc & 1u))); }
  return ~crc;
}
constexpr std::array<int, 5> kPrimes{2, 3, 5, 7, 11};
template<std::size_t N> constexpr int sum(const std::array<int, N>& a) { int t = 0; for (int x : a) t += x; return t; }
static_assert(sum(kPrimes) == 28);
int main() {
  std::cout << std::hex << std::uppercase << std::setfill('0') << std::setw(8) << crc32("123456789") << std::dec << '\n';
  uint8_t b = 250; b += 10; int8_t sb = static_cast<int8_t>(200); uint16_t u16 = 65535; ++u16;
  std::cout << int(b) << ' ' << int(sb) << ' ' << u16 << '\n';
  uint64_t h = 1469598103934665603ULL; for (char c : std::string("abc")) { h ^= static_cast<uint8_t>(c); h *= 1099511628211ULL; }
  std::cout << h << '\n' << sum(kPrimes) << ' ' << kPrimes.back() << ' ' << (1ULL << 40) << ' ' << (-17 / 5) << ' ' << (-17 % 5) << '\n';
  std::cout << std::setfill(' ') << std::fixed << std::setprecision(3) << std::setw(10) << 3.14159 << '|' << std::left << std::setw(8) << 2.5 << "|\n";
}
