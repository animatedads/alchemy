#include <iostream>
#include <ratio>
#include <string>
template <int M, int S> struct Dim { static constexpr int m = M, s = S; }; template <class D> class Qty { double v; public: constexpr explicit Qty(double x) : v(x) {} constexpr double raw() const { return v; } constexpr Qty operator+(Qty o) const { return Qty(v + o.v); } constexpr Qty operator-(Qty o) const { return Qty(v - o.v); } constexpr bool operator<(Qty o) const { return v < o.v; } friend constexpr Qty operator*(double k, Qty q) { return Qty(k * q.v); } };
template <int A, int B, int C, int D> constexpr auto operator*(Qty<Dim<A, B>> x, Qty<Dim<C, D>> y) { return Qty<Dim<A + C, B + D>>(x.raw() * y.raw()); } template <int A, int B, int C, int D> constexpr auto operator/(Qty<Dim<A, B>> x, Qty<Dim<C, D>> y) { return Qty<Dim<A - C, B - D>>(x.raw() / y.raw()); } template <int A, int B> std::ostream& operator<<(std::ostream& o, Qty<Dim<A, B>> q) { o << q.raw(); if (A) o << "m" << A; if (B) o << "s" << B; return o; }
using Len = Qty<Dim<1, 0>>; using Time = Qty<Dim<0, 1>>; constexpr Len operator""_m(long double x) { return Len(static_cast<double>(x)); }
int main() { Len a(100), b(20); Time t(8); auto v = (a - b) / t; std::cout << v << ' ' << v / t << ' ' << a * b << ' ' << 2 * a << (b < a) << '\n'; }
