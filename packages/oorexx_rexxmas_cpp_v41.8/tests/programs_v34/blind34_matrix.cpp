#include <iostream>
#include <vector>
#include <stdexcept>
template<typename T> class Matrix {
  std::size_t r_, c_; std::vector<T> d_;
public:
  Matrix(std::size_t r, std::size_t c, T init = T{}) : r_(r), c_(c), d_(r * c, init) {}
  T& operator()(std::size_t i, std::size_t j) { return d_.at(i * c_ + j); }
  const T& operator()(std::size_t i, std::size_t j) const { return d_.at(i * c_ + j); }
  std::size_t rows() const { return r_; } std::size_t cols() const { return c_; }
  Matrix operator*(const Matrix& o) const {
    if (c_ != o.r_) throw std::invalid_argument("shape");
    Matrix out(r_, o.c_);
    for (std::size_t i = 0; i < r_; ++i) for (std::size_t j = 0; j < o.c_; ++j)
      for (std::size_t k = 0; k < c_; ++k) out(i, j) += (*this)(i, k) * o(k, j);
    return out;
  }
  Matrix& operator+=(const Matrix& o) { for (std::size_t i = 0; i < d_.size(); ++i) d_[i] += o.d_[i]; return *this; }
  friend Matrix operator+(Matrix a, const Matrix& b) { a += b; return a; }
  friend std::ostream& operator<<(std::ostream& os, const Matrix& m) {
    for (std::size_t i = 0; i < m.r_; ++i) { for (std::size_t j = 0; j < m.c_; ++j) os << (j ? " " : "") << m(i, j); os << '\n'; }
    return os; }
};
int main() {
  Matrix<double> a(2, 3), b(3, 2, 0.5);
  for (int i = 0; i < 2; ++i) for (int j = 0; j < 3; ++j) a(i, j) = i * 3 + j;
  std::cout << a * b << a + a;
  try { a * a; } catch (const std::invalid_argument& e) { std::cout << "error: " << e.what() << '\n'; }
  try { a(5, 5) = 1; } catch (const std::out_of_range&) { std::cout << "range\n"; }
}
