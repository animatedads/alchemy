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
template <class T> class Poly { std::vector<T> c; void trim() { while (c.size() > 1 && c.back() == T{}) c.pop_back(); } public:
    Poly(std::initializer_list<T> l) : c(l) { if (c.empty()) c.push_back(T{}); trim(); } explicit Poly(std::vector<T> v) : c(std::move(v)) { trim(); }
    friend Poly operator+(Poly a, const Poly& b) { a.c.resize(std::max(a.c.size(), b.c.size())); for (std::size_t i = 0; i < b.c.size(); ++i) a.c[i] += b.c[i]; a.trim(); return a; }
    friend Poly operator*(const Poly& a, const Poly& b) { std::vector<T> r(a.c.size() + b.c.size() - 1); for (std::size_t i = 0; i < a.c.size(); ++i) for (std::size_t j = 0; j < b.c.size(); ++j) r[i + j] += a.c[i] * b.c[j]; return Poly(std::move(r)); }
    Poly derivative() const { if (c.size() == 1) return {T{}}; std::vector<T> r; for (std::size_t i = 1; i < c.size(); ++i) r.push_back(c[i] * static_cast<T>(i)); return Poly(r); }
    T operator()(T x) const { return std::accumulate(c.rbegin(), c.rend(), T{}, [x](T acc, T k) { return acc * x + k; }); }
    std::size_t degree() const { return c.size() - 1; }
    friend std::ostream& operator<<(std::ostream& os, const Poly& p) { bool first = true; for (std::size_t i = p.c.size(); i-- > 0;) { T k = p.c[i]; if (k == T{}) continue; os << (k < T{} ? "-" : first ? "" : "+"); if (std::abs(k) != 1 || i == 0) os << std::abs(k); if (i) os << 'x'; if (i > 1) os << '^' << i; first = false; } if (first) os << 0; return os; } };
int main() { Poly<int> p{1, -3, 0, 2}, q{-1, 1}; std::cout << p << " | " << p * q << " | " << p + Poly<int>{0, 0, 0, -2} << " | " << p.derivative() << " | " << p(2) << ' ' << (p * q).degree() << " | "; Poly<double> d{0.5, 0, 1.5}; std::cout << d << ' ' << d(2.0) << ' ' << Poly<int>{0} << '\n'; }
