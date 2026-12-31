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
template <class E> struct Expr { const E& self() const { return static_cast<const E&>(*this); } };
struct Vec : Expr<Vec> { std::vector<double> d; explicit Vec(std::size_t n = 0, double x = 0) : d(n, x) {} Vec(std::initializer_list<double> l) : d(l) {} template <class E> Vec(const Expr<E>& e) { const E& s = e.self(); d.reserve(s.size()); for (std::size_t i = 0; i < s.size(); ++i) d.push_back(s[i]); } double operator[](std::size_t i) const { return d[i]; } std::size_t size() const { return d.size(); } };
template <class A, class B, class Op> struct Bin : Expr<Bin<A, B, Op>> { const A& a; const B& b; Bin(const A& x, const B& y) : a(x), b(y) {} double operator[](std::size_t i) const { return Op::apply(a[i], b[i]); } std::size_t size() const { return a.size(); } };
struct Add { static double apply(double x, double y) { return x + y; } }; struct Mul { static double apply(double x, double y) { return x * y; } };
template <class A, class B> Bin<A, B, Add> operator+(const Expr<A>& a, const Expr<B>& b) { return {a.self(), b.self()}; }
template <class A, class B> Bin<A, B, Mul> operator*(const Expr<A>& a, const Expr<B>& b) { return {a.self(), b.self()}; }
template <class E> double sum(const Expr<E>& e) { double t = 0; for (std::size_t i = 0; i < e.self().size(); ++i) t += e.self()[i]; return t; }
int main() { Vec a{1, 2, 3}, b{4, 5, 6}, c(3, 0.5); Vec r = a + b * c; for (std::size_t i = 0; i < r.size(); ++i) std::cout << r[i] << ' '; std::cout << sum(a * b) << ' ' << sum(a + b + c) << '\n'; }
