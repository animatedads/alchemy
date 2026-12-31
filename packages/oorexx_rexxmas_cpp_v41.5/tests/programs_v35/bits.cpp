#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <numeric>
#include <sstream>
#include <iomanip>
#include <optional>
#include <array>
#include <queue>
#include <stack>
#include <deque>
#include <list>
#include <unordered_map>
#include <unordered_set>
#include <variant>
#include <tuple>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <cassert>
#include <climits>
#include <chrono>
constexpr unsigned popcnt(std::uint32_t x) { x = x - ((x >> 1) & 0x55555555u); x = (x & 0x33333333u) + ((x >> 2) & 0x33333333u); return (((x + (x >> 4)) & 0x0F0F0F0Fu) * 0x01010101u) >> 24; }
constexpr std::array<std::uint32_t, 256> table() { std::array<std::uint32_t, 256> t{}; for (std::uint32_t i = 0; i < 256; ++i) { std::uint32_t c = i; for (int k = 0; k < 8; ++k) c = c & 1 ? 0xEDB88320u ^ (c >> 1) : c >> 1; t[i] = c; } return t; }
constexpr auto crc_table = table();
std::uint32_t crc(std::string_view s) { std::uint32_t c = ~0u; for (unsigned char ch : s) c = crc_table[(c ^ ch) & 0xFF] ^ (c >> 8); return ~c; }
std::uint64_t rotl(std::uint64_t x, int k) { return (x << k) | (x >> (64 - k)); }
class Rng { std::uint64_t s[2]; public: Rng(std::uint64_t a, std::uint64_t b) : s{a, b} {} std::uint64_t operator()() { std::uint64_t a = s[0], b = s[1], r = a + b; b ^= a; s[0] = rotl(a, 24) ^ b ^ (b << 16); s[1] = rotl(b, 37); return r; } };
static_assert(popcnt(0xFFu) == 8 && crc_table[1] == 0x77073096u);
int main() { std::cout << popcnt(0xF0F0u) << ' ' << std::hex << crc("123456789") << ' ' << std::showbase << rotl(0x8000000000000001ull, 4) << std::dec << ' '; Rng r(1, 2); std::uint64_t acc = 0; for (int i = 0; i < 20; ++i) acc ^= r(); std::cout << acc << ' '; std::int8_t n = static_cast<std::int8_t>(200); std::uint8_t m = static_cast<std::uint8_t>(-3); std::cout << +n << ' ' << +m << ' ' << (n >> 2) << ' ' << (m << 2) << ' ' << (~m & 0xF) << ' ' << (1ull << 40) << '\n'; }
