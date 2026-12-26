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
template <typename T, std::size_t R, std::size_t C>
struct Mat {
    std::array<T, R * C> d{};
    constexpr T& at(std::size_t r, std::size_t c) { return d[r * C + c]; }
    constexpr const T& at(std::size_t r, std::size_t c) const { return d[r * C + c]; }
    template <std::size_t K> Mat<T, R, K> operator*(const Mat<T, C, K>& o) const {
        Mat<T, R, K> m; for (std::size_t i = 0; i < R; ++i) for (std::size_t j = 0; j < K; ++j) for (std::size_t k = 0; k < C; ++k) m.at(i, j) += at(i, k) * o.at(k, j); return m;
    }
    Mat<T, C, R> transposed() const { Mat<T, C, R> m; for (std::size_t i = 0; i < R; ++i) for (std::size_t j = 0; j < C; ++j) m.at(j, i) = at(i, j); return m; }
};
template <typename T, std::size_t R, std::size_t C> std::ostream& operator<<(std::ostream& o, const Mat<T, R, C>& m) { for (std::size_t i = 0; i < R; ++i) for (std::size_t j = 0; j < C; ++j) o << m.at(i, j) << (j + 1 < C ? ' ' : '\n'); return o; }
int main() { Mat<int, 2, 3> a{{1, 2, 3, 4, 5, 6}}; auto b = a.transposed(); std::cout << a * b << b * a; Mat<double, 1, 1> z; std::cout << z; static_assert(sizeof(a) == 24); }
