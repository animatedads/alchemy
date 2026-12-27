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
#include <bitset>
#include <cstddef>
#include <cstdio>
#include <compare>
class Big { std::vector<std::uint32_t> d; void trim() { while (!d.empty() && d.back() == 0) d.pop_back(); } public: Big(std::uint64_t v = 0) { while (v) { d.push_back(static_cast<std::uint32_t>(v)); v >>= 32; } } static Big parse(std::string_view s) { Big r; for (char c : s) { r = r * Big(10); r += Big(static_cast<std::uint64_t>(c - '0')); } return r; } Big& operator+=(const Big& o) { std::uint64_t c = 0; for (std::size_t i = 0; i < std::max(d.size(), o.d.size()) || c; ++i) { if (i == d.size()) d.push_back(0); c += d[i] + static_cast<std::uint64_t>(i < o.d.size() ? o.d[i] : 0); d[i] = static_cast<std::uint32_t>(c); c >>= 32; } return *this; } Big& operator-=(const Big& o) { std::int64_t b = 0; for (std::size_t i = 0; i < d.size(); ++i) { std::int64_t t = static_cast<std::int64_t>(d[i]) - b - (i < o.d.size() ? o.d[i] : 0); b = t < 0; d[i] = static_cast<std::uint32_t>(t + (b << 32)); } trim(); return *this; } friend Big operator*(const Big& a, const Big& b) { Big r; r.d.assign(a.d.size() + b.d.size(), 0); for (std::size_t i = 0; i < a.d.size(); ++i) { std::uint64_t c = 0; for (std::size_t j = 0; j < b.d.size() || c; ++j) { c += r.d[i + j] + static_cast<std::uint64_t>(a.d[i]) * (j < b.d.size() ? b.d[j] : 0); r.d[i + j] = static_cast<std::uint32_t>(c); c >>= 32; } } r.trim(); return r; } std::strong_ordering operator<=>(const Big& o) const { if (d.size() != o.d.size()) return d.size() <=> o.d.size(); for (std::size_t i = d.size(); i-- > 0;) if (d[i] != o.d[i]) return d[i] <=> o.d[i]; return std::strong_ordering::equal; } bool operator==(const Big&) const = default; std::uint32_t divmod(std::uint32_t m) { std::uint64_t r = 0; for (std::size_t i = d.size(); i-- > 0;) { r = r << 32 | d[i]; d[i] = static_cast<std::uint32_t>(r / m); r %= m; } trim(); return static_cast<std::uint32_t>(r); } std::string str() const { if (d.empty()) return "0"; Big t = *this; std::string s; while (!t.d.empty()) { std::string p = std::to_string(t.divmod(1000000000)); if (!t.d.empty()) p.insert(0, 9 - p.size(), '0'); s.insert(0, p); } return s; } };
std::uint64_t modpow(std::uint64_t b, std::uint64_t e, std::uint64_t m) { std::uint64_t r = 1 % m; for (b %= m; e; e >>= 1, b = b * b % m) if (e & 1) r = r * b % m; return r; }
int main() { Big f(1); for (std::uint64_t i = 2; i <= 30; ++i) f = f * Big(i); std::cout << f.str() << ' '; Big a = Big::parse("123456789012345678901234567890"), b = Big::parse("987654321"); std::cout << (a * b).str() << ' '; Big c = a; c -= b; c += Big(1); std::cout << c.str() << ' ' << (c < a) << (a == Big::parse("123456789012345678901234567890")) << ' '; const std::uint64_t n = 3233, e = 17, d = 413; for (char ch : std::string("OK")) { auto m = modpow(static_cast<std::uint64_t>(ch), e, n); std::cout << m << (modpow(m, d, n) == static_cast<std::uint64_t>(ch)) << ' '; } std::cout << '\n'; }
