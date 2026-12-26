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
template <std::size_t R, std::size_t C, class T = double> class Matrix { std::array<T, R * C> a{}; public: Matrix() = default; Matrix(std::initializer_list<std::initializer_list<T>> rows) { std::size_t i = 0; for (const auto& r : rows) for (const T& x : r) a.at(i++) = x; } T& operator()(std::size_t r, std::size_t c) { return a[r * C + c]; } const T& operator()(std::size_t r, std::size_t c) const { return a[r * C + c]; } static constexpr Matrix identity() requires(R == C) { Matrix m; for (std::size_t i = 0; i < R; ++i) m(i, i) = T{1}; return m; } Matrix<C, R, T> transposed() const { Matrix<C, R, T> m; for (std::size_t i = 0; i < R; ++i) for (std::size_t j = 0; j < C; ++j) m(j, i) = (*this)(i, j); return m; } bool operator==(const Matrix&) const = default; friend std::ostream& operator<<(std::ostream& os, const Matrix& m) { for (std::size_t i = 0; i < R; ++i) { os << (i ? ";" : "["); for (std::size_t j = 0; j < C; ++j) os << (j ? " " : "") << m(i, j); } return os << ']'; } };
template <std::size_t A, std::size_t B, std::size_t C, class T> Matrix<A, C, T> operator*(const Matrix<A, B, T>& x, const Matrix<B, C, T>& y) { Matrix<A, C, T> r; for (std::size_t i = 0; i < A; ++i) for (std::size_t j = 0; j < C; ++j) for (std::size_t k = 0; k < B; ++k) r(i, j) += x(i, k) * y(k, j); return r; }
template <std::size_t N, class T> Matrix<N, N, T> power(Matrix<N, N, T> b, unsigned e) { auto r = Matrix<N, N, T>::identity(); for (; e; e >>= 1, b = b * b) if (e & 1) r = r * b; return r; }
int main() { Matrix<2, 3, int> a{{1, 2, 3}, {4, 5, 6}}; std::cout << a << a.transposed() << a * a.transposed() << ' '; Matrix<2, 2, long> f{{1, 1}, {1, 0}}; std::cout << power(f, 50)(0, 1) << ' ' << (power(f, 0) == Matrix<2, 2, long>::identity()) << ' '; Matrix<1, 2> d{{0.5, 1.25}}; std::cout << d << '\n'; }
