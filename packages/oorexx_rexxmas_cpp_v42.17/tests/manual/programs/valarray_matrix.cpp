// matrix work on valarray, constexpr tables, numerics
#include <array>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <type_traits>
#include <valarray>
constexpr double root(double x) { if (std::is_constant_evaluated()) { double g = x; for (int i = 0; i < 30; ++i) g = (g + x / g) / 2; return g; } return std::sqrt(x); }
template <std::size_t N> constexpr std::array<double, N> table() { std::array<double, N> t{}; for (std::size_t i = 0; i < N; ++i) t[i] = root(double(i + 1)); return t; }
class Mat {
  std::size_t r_, c_; std::valarray<double> d_;
public:
  Mat(std::size_t r, std::size_t c, double v = 0) : r_(r), c_(c), d_(v, r * c) {}
  Mat(std::size_t r, std::size_t c, std::initializer_list<double> l) : r_(r), c_(c), d_(l) {}
  double& operator()(std::size_t i, std::size_t j) { return d_[i * c_ + j]; } double operator()(std::size_t i, std::size_t j) const { return d_[i * c_ + j]; }
  std::valarray<double> row(std::size_t i) const { return d_[std::slice(i * c_, c_, 1)]; } std::valarray<double> col(std::size_t j) const { return d_[std::slice(j, r_, c_)]; }
  void scaleRow(std::size_t i, double k) { d_[std::slice(i * c_, c_, 1)] *= std::valarray<double>(k, c_); }
  friend Mat operator*(const Mat& a, const Mat& b) { Mat m(a.r_, b.c_); for (std::size_t i = 0; i < a.r_; ++i) for (std::size_t j = 0; j < b.c_; ++j) m(i, j) = (a.row(i) * b.col(j)).sum(); return m; }
  Mat& operator+=(const Mat& o) { d_ += o.d_; return *this; } Mat& operator+=(double k) { d_ += k; return *this; }
  friend std::ostream& operator<<(std::ostream& o, const Mat& m) { for (std::size_t i = 0; i < m.r_; ++i) { for (double x : m.row(i)) o << std::setw(8) << x; o << '\n'; } return o; }
  double norm() const { return std::sqrt(std::pow(d_, 2.0).sum()); }
};
int main() {
  constexpr auto t = table<5>(); static_assert(t[3] == 2.0); std::cout << std::fixed << std::setprecision(3); for (double x : t) std::cout << x << ' '; std::cout << root(2) << '\n';
  Mat a(2, 3, {1, 2, 3, 4, 5, 6}), b(3, 2, {7, 8, 9, 10, 11, 12}); auto c = a * b; std::cout << c; c.scaleRow(1, 0.5); c += 1; c += Mat(2, 2, 2); std::cout << c << c.norm() << '\n';
  std::valarray<double> v(6); std::iota(std::begin(v), std::end(v), 1.0); std::valarray<bool> odd = v.apply([](double x) { return std::fmod(x, 2) == 1 ? 1.0 : 0.0; }) > 0.5; v[odd] = 0.0; std::cout << v.sum() << ' ' << v.cshift(2)[1] << ' ' << std::abs(v - v.max()).max() << '\n';
}
