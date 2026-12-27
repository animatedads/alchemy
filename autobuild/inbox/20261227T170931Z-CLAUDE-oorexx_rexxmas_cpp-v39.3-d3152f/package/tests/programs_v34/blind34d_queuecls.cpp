#include <iostream>
#include <array>
#include <optional>
#include <string>
#include <utility>
template<typename T, std::size_t Cap> class Ring { std::array<std::optional<T>, Cap> buf; std::size_t head = 0, count = 0; public: bool push(T v) { if (count == Cap) return false; buf[(head + count++) % Cap] = std::move(v); return true; } std::optional<T> pop() { if (!count) return std::nullopt; auto v = std::exchange(buf[head], std::nullopt); head = (head + 1) % Cap; --count; return v; } std::size_t size() const { return count; } static constexpr std::size_t capacity() { return Cap; } template<typename F> void each(F f) const { for (std::size_t i = 0; i < count; ++i) f(*buf[(head + i) % Cap]); } };
template<typename T> class Matrix2 { T a[2][2]; public: Matrix2(T w, T x, T y, T z) : a{{w, x}, {y, z}} {} Matrix2 operator*(const Matrix2& o) const { return {a[0][0] * o.a[0][0] + a[0][1] * o.a[1][0], a[0][0] * o.a[0][1] + a[0][1] * o.a[1][1], a[1][0] * o.a[0][0] + a[1][1] * o.a[1][0], a[1][0] * o.a[0][1] + a[1][1] * o.a[1][1]}; } T operator()(int i, int j) const { return a[i][j]; } };
template<typename M> M power(M b, unsigned n, M id) { while (n) { if (n & 1) id = id * b; b = b * b; n >>= 1; } return id; }
int main() { Ring<std::string, 3> r; for (auto s : {"a", "b", "c", "d"}) std::cout << r.push(s); std::cout << *r.pop() << r.size(); r.push("e"); r.each([](const std::string& s) { std::cout << ' ' << s; }); while (auto v = r.pop()) std::cout << *v; std::cout << r.pop().has_value() << Ring<int, 8>::capacity() << '\n'; auto f = power(Matrix2<long>(1, 1, 1, 0), 60, Matrix2<long>(1, 0, 0, 1)); std::cout << f(0, 1) << '\n'; }
