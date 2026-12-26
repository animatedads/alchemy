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
using Bytes = std::vector<std::uint8_t>;
class BitWriter { Bytes b; unsigned cur = 0; int n = 0; public: void put(unsigned v, int bits) { for (int i = bits - 1; i >= 0; --i) { cur = cur << 1 | (v >> i & 1u); if (++n == 8) { b.push_back(static_cast<std::uint8_t>(cur)); cur = 0; n = 0; } } } Bytes finish() { if (n) put(0, 8 - n); return std::move(b); } };
class BitReader { const Bytes& b; std::size_t p = 0; public: explicit BitReader(const Bytes& x) : b(x) {} unsigned get(int bits) { unsigned v = 0; while (bits--) { v = v << 1 | (b[p >> 3] >> (7 - (p & 7)) & 1); ++p; } return v; } };
Bytes pack(const std::string& s) { BitWriter w; w.put(static_cast<unsigned>(s.size()), 16); for (std::size_t i = 0; i < s.size();) { std::size_t j = i; while (j < s.size() && s[j] == s[i] && j - i < 8) ++j; w.put(j - i - 1, 3); w.put(static_cast<unsigned char>(s[i]), 7); i = j; } return w.finish(); }
std::string unpack(const Bytes& b) { BitReader r(b); std::string s; for (unsigned n = r.get(16); s.size() < n;) { unsigned k = r.get(3) + 1; s.append(k, static_cast<char>(r.get(7))); } return s; }
int main() { std::string t = "aaaaaaaaaaaabbbcddddd!!"; auto b = pack(t); std::cout << t.size() << "->" << b.size() << ' '; for (auto x : b) std::cout << std::hex << std::setw(2) << std::setfill('0') << +x; std::cout << std::dec << ' ' << (unpack(b) == t) << '\n'; }
