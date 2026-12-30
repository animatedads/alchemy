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
std::string roman(int n) { static const std::pair<int, const char*> t[] = {{1000, "M"}, {900, "CM"}, {500, "D"}, {400, "CD"}, {100, "C"}, {90, "XC"}, {50, "L"}, {40, "XL"}, {10, "X"}, {9, "IX"}, {5, "V"}, {4, "IV"}, {1, "I"}}; std::string s; for (const auto& [v, r] : t) while (n >= v) { s += r; n -= v; } return s; }
std::string base(long long n, unsigned b) { if (n == 0) return "0"; const bool neg = n < 0; unsigned long long u = neg ? 0ull - static_cast<unsigned long long>(n) : static_cast<unsigned long long>(n); std::string s; while (u) { s.push_back("0123456789abcdefghijklmnopqrstuvwxyz"[u % b]); u /= b; } if (neg) s.push_back('-'); std::reverse(s.begin(), s.end()); return s; }
std::string commas(long n) { auto s = std::to_string(n); for (int i = static_cast<int>(s.size()) - 3; i > (n < 0 ? 1 : 0); i -= 3) s.insert(static_cast<std::size_t>(i), ","); return s; }
int main() { std::cout << roman(1994) << ' ' << roman(3888) << ' ' << base(-255, 16) << ' ' << base(LLONG_MIN, 2).size() << ' ' << base(35, 36) << ' ' << commas(-1234567) << ' ' << commas(999) << ' ' << commas(1000) << ' '; std::printf("%05.1f|%-6s|%+d|%x|%c|%%|%6.2e\n", 3.14159, "ab", 7, 48879u, 'z', 12345.678); std::cout << std::setprecision(3) << 1234.5 << ' ' << 0.00012345 << ' ' << 1e10 << ' ' << std::fixed << 2.0 / 3 << ' ' << std::scientific << 12345.678 << ' ' << std::defaultfloat << 100.0 << ' ' << 1e5 << ' ' << 1e6 << '\n'; }
