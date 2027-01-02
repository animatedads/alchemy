// numeric code: matrix views, simpson, rk4, newton, statistics, bit tricks
#include <array>
#include <bit>
#include <bitset>
#include <cmath>
#include <complex>
#include <concepts>
#include <cstdint>
#include <iomanip>
#include <iostream>
#include <numbers>
#include <numeric>
#include <random>
#include <span>
#include <valarray>
#include <vector>
template <std::floating_point T, std::invocable<T> F> T simpson(F f, T a, T b, int n) { T h = (b - a) / n, s = f(a) + f(b); for (int i = 1; i < n; ++i) s += f(a + i * h) * (i & 1 ? 4 : 2); return s * h / 3; }
template <std::size_t N, class F> std::array<double, N> rk4(F f, std::array<double, N> y, double t, double h) { auto add = [](auto a, const auto& b, double k) { for (std::size_t i = 0; i < N; ++i) a[i] += k * b[i]; return a; }; auto k1 = f(t, y), k2 = f(t + h / 2, add(y, k1, h / 2)), k3 = f(t + h / 2, add(y, k2, h / 2)), k4 = f(t + h, add(y, k3, h)); for (std::size_t i = 0; i < N; ++i) y[i] += h / 6 * (k1[i] + 2 * k2[i] + 2 * k3[i] + k4[i]); return y; }
class Matrix { std::size_t r_, c_; std::vector<double> d_; public: Matrix(std::size_t r, std::size_t c, std::initializer_list<double> l = {}) : r_(r), c_(c), d_(l) { d_.resize(r * c); } double& operator()(std::size_t i, std::size_t j) { return d_[i * c_ + j]; } double operator()(std::size_t i, std::size_t j) const { return d_[i * c_ + j]; } std::span<double> row(std::size_t i) { return {d_.data() + i * c_, c_}; }
  double det() const { Matrix m = *this; double d = 1; for (std::size_t i = 0; i < r_; ++i) { std::size_t p = i; for (std::size_t j = i + 1; j < r_; ++j) if (std::fabs(m(j, i)) > std::fabs(m(p, i))) p = j; if (m(p, i) == 0) return 0; if (p != i) { auto a = m.row(i), b = m.row(p); std::swap_ranges(a.begin(), a.end(), b.begin()); d = -d; } d *= m(i, i); for (std::size_t j = i + 1; j < r_; ++j) { double k = m(j, i) / m(i, i); for (std::size_t c = i; c < c_; ++c) m(j, c) -= k * m(i, c); } } return d; } };
template <class It> auto stats(It b, It e) { double m = 0, s = 0; long n = 0; for (; b != e; ++b) { double d = *b - m; m += d / ++n; s += d * (*b - m); } struct R { double mean, sd; long n; }; return R{m, n > 1 ? std::sqrt(s / (n - 1)) : 0, n}; }

constexpr std::uint32_t reverse_bits(std::uint32_t x) { x = (x >> 16) | (x << 16); x = ((x & 0xff00ff00u) >> 8) | ((x & 0x00ff00ffu) << 8); x = ((x & 0xf0f0f0f0u) >> 4) | ((x & 0x0f0f0f0fu) << 4); x = ((x & 0xccccccccu) >> 2) | ((x & 0x33333333u) << 2); return ((x & 0xaaaaaaaau) >> 1) | ((x & 0x55555555u) << 1); }
int main() {
  std::cout << std::setprecision(12) << simpson([](double x) { return std::sin(x); }, 0.0, std::numbers::pi, 100) << ' ' << simpson<float>([](float x) { return x * x; }, 0, 3, 10) << '\n';
  std::array<double, 2> y{1, 0}; for (int i = 0; i < 100; ++i) y = rk4(  [](double, const std::array<double, 2>& s) { return std::array<double, 2>{s[1], -s[0]}; }, y, i * 0.01, 0.01); std::cout << std::fixed << std::setprecision(8) << y[0] << ' ' << std::cos(1.0) - y[0] << std::defaultfloat << '\n';
  Matrix m(3, 3, {2, -1, 0, -1, 2, -1, 0, -1, 2}); std::cout << std::setprecision(6) << m.det() << ' ' << Matrix(2, 2, {0, 1, 1, 0}).det() << ' ' << Matrix(2, 2).det() << '\n'; auto r = m.row(1); std::cout << std::accumulate(r.begin(), r.end(), 0.0) << r.size() << '\n';
  static_assert(reverse_bits(1) == 0x80000000u); std::cout << std::hex << reverse_bits(0x12345678) << std::dec << ' ' << std::popcount(0xffu) << std::countl_zero(1u) << std::bit_width(1000u) << std::bit_ceil(1000u) << ' ' << std::rotl(std::uint8_t(0x81), 1) + 0 << ' ' << std::bitset<8>(std::bit_cast<std::uint32_t>(1.5f) >> 20) << '\n';
  std::mt19937 gen(42); unsigned long long x = 0; for (int i = 0; i < 5; ++i) x = x * 31 + gen() % 100; std::cout << x << '\n'; std::valarray<double> va{1, 2, 3, 4}; va = va * va + 1.0; std::cout << va.sum() << ' ' << va.max() << ' ' << std::valarray<double>(va[std::slice(0, 2, 2)]).sum() << '\n';
}
