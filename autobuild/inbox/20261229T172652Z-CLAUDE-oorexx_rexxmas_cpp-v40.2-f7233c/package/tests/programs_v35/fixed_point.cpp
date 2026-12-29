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
template <int Frac> class Fixed { std::int32_t raw = 0; struct Raw {}; constexpr Fixed(Raw, std::int32_t r) : raw(r) {} public: constexpr Fixed() = default; constexpr Fixed(int v) : raw(v * (1 << Frac)) {} constexpr explicit Fixed(double v) : raw(static_cast<std::int32_t>(v * (1 << Frac) + (v < 0 ? -0.5 : 0.5))) {} static constexpr Fixed from_raw(std::int32_t r) { return {Raw{}, r}; }
    constexpr Fixed& operator+=(Fixed o) { raw += o.raw; return *this; } friend constexpr Fixed operator+(Fixed a, Fixed b) { return a += b; } friend constexpr Fixed operator-(Fixed a) { return from_raw(-a.raw); } friend constexpr Fixed operator*(Fixed a, Fixed b) { return from_raw(static_cast<std::int32_t>((static_cast<std::int64_t>(a.raw) * b.raw) >> Frac)); } friend constexpr Fixed operator/(Fixed a, Fixed b) { return from_raw(static_cast<std::int32_t>((static_cast<std::int64_t>(a.raw) << Frac) / b.raw)); }
    friend constexpr auto operator<=>(Fixed, Fixed) = default; constexpr explicit operator double() const { return static_cast<double>(raw) / (1 << Frac); } constexpr int raw_value() const { return raw; } template <int G> constexpr Fixed<G> to() const { if constexpr (G >= Frac) return Fixed<G>::from_raw(raw * (1 << (G - Frac))); else return Fixed<G>::from_raw(raw >> (Frac - G)); } };
using Q8 = Fixed<8>; constexpr Q8 half{0.5}; static_assert(half.raw_value() == 128); static_assert((half + 1) > half);
int main() { Q8 a = 3, b{1.25}; std::cout << double(a * b) << ' ' << double(a / b) << ' ' << double(-b) << ' ' << (a > b) << (a == Q8(3)) << ' ' << b.to<4>().raw_value() << ' ' << double(b.to<16>()) << ' '; Q8 s; for (int i = 0; i < 4; ++i) s += half * i; std::cout << double(s) << ' ' << std::max(a, b).raw_value() << '\n'; }
