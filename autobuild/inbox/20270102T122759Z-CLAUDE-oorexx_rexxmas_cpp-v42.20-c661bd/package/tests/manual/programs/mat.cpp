#include <iostream>
#include <vector>
#include <stdexcept>
#include <initializer_list>
#include <cmath>
#include <iomanip>
#include <numeric>
#include <algorithm>
#include <sstream>
template<class T = double> class Matrix {
  std::size_t r_, c_; std::vector<T> d;
public:
  Matrix(std::size_t r, std::size_t c, T v = {}) : r_(r), c_(c), d(r * c, v) {}
  Matrix(std::initializer_list<std::initializer_list<T>> l) : r_(l.size()), c_(l.begin()->size()) { for (auto& row : l) { if (row.size() != c_) throw std::invalid_argument("ragged"); d.insert(d.end(), row.begin(), row.end()); } }
  T& operator()(std::size_t i, std::size_t j) { return d[i * c_ + j]; }
  const T& operator()(std::size_t i, std::size_t j) const { return d[i * c_ + j]; }
  std::size_t rows() const noexcept { return r_; } std::size_t cols() const noexcept { return c_; }
  static Matrix identity(std::size_t n) { Matrix m(n, n); for (std::size_t i = 0; i < n; ++i) m(i, i) = 1; return m; }
  friend Matrix operator*(const Matrix& a, const Matrix& b) {
    if (a.c_ != b.r_) throw std::invalid_argument("shape " + std::to_string(a.c_) + "x" + std::to_string(b.r_));
    Matrix out(a.r_, b.c_);
    for (std::size_t i = 0; i < a.r_; ++i) for (std::size_t j = 0; j < b.c_; ++j) for (std::size_t k = 0; k < a.c_; ++k) out(i, j) += a(i, k) * b(k, j);
    return out;
  }
  Matrix& operator+=(const Matrix& o) { std::transform(d.begin(), d.end(), o.d.begin(), d.begin(), std::plus<T>()); return *this; }
  Matrix pow(unsigned n) const { Matrix result = identity(r_), base = *this; while (n) { if (n & 1) result = result * base; base = base * base; n >>= 1; } return result; }
  T det() const { auto m = *this; T det = 1; for (std::size_t i = 0; i < r_; ++i) { std::size_t p = i; while (p < r_ && std::abs(m(p, i)) < 1e-12) ++p; if (p == r_) return 0; if (p != i) { for (std::size_t j = 0; j < c_; ++j) std::swap(m(i, j), m(p, j)); det = -det; } det *= m(i, i); for (std::size_t k = i + 1; k < r_; ++k) { T f = m(k, i) / m(i, i); for (std::size_t j = i; j < c_; ++j) m(k, j) -= f * m(i, j); } } return det; }
  friend std::ostream& operator<<(std::ostream& os, const Matrix& m) { for (std::size_t i = 0; i < m.r_; ++i) { for (std::size_t j = 0; j < m.c_; ++j) os << std::setw(6) << m(i, j); os << '\n'; } return os; }
};
int main() {
  Matrix<long long> f{{1, 1}, {1, 0}};
  std::cout << f.pow(40)(0, 1) << '\n' << f.pow(5);
  Matrix<> a{{2, 1, 1}, {1, 3, 2}, {1, 0, 0}};
  std::cout << "det " << a.det() << '\n' << a * Matrix<>::identity(3);
  a += a; std::cout << std::fixed << std::setprecision(2) << a << a.det() << '\n';
  try { a * Matrix<>(2, 2); } catch (const std::invalid_argument& e) { std::cout << e.what() << '\n'; }
  try { Matrix<int> bad{{1}, {1, 2}}; } catch (std::exception& e) { std::cout << e.what() << '\n'; }
  std::ostringstream os; os << Matrix<int>(2, 3, 7); std::cout << os.str().size() << '\n';
}
