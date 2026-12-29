#include <iostream>
#include <numeric>
#include <stdexcept>
#include <compare>
#include <vector>
class Rational { long n, d; void norm() { if (d == 0) throw std::domain_error("zero denominator"); if (d < 0) { n = -n; d = -d; } long g = std::gcd(n, d); if (g > 1) { n /= g; d /= g; } }
public: constexpr Rational(long a = 0, long b = 1) : n(a), d(b) { norm(); } long num() const { return n; } long den() const { return d; }
  Rational& operator+=(const Rational& o) { n = n * o.d + o.n * d; d *= o.d; norm(); return *this; } Rational& operator*=(const Rational& o) { n *= o.n; d *= o.d; norm(); return *this; } Rational operator-() const { return {-n, d}; }
  friend Rational operator+(Rational a, const Rational& b) { return a += b; } friend Rational operator-(const Rational& a, const Rational& b) { return a + -b; } friend Rational operator*(Rational a, const Rational& b) { return a *= b; } friend Rational operator/(const Rational& a, const Rational& b) { return a * Rational(b.d, b.n); }
  friend bool operator==(const Rational&, const Rational&) = default; friend std::strong_ordering operator<=>(const Rational& a, const Rational& b) { return a.n * b.d <=> b.n * a.d; }
  explicit operator double() const { return static_cast<double>(n) / d; } friend std::ostream& operator<<(std::ostream& o, const Rational& r) { o << r.n; if (r.d != 1) o << '/' << r.d; return o; } };
int main() { Rational a(1, 2), b(3, -4); std::cout << a + b << ' ' << a - b << ' ' << a * b << ' ' << a / b << ' ' << -a << ' ' << a + 1 << ' ' << 2 * a << '\n'; std::cout << (a > b) << (a == Rational(2, 4)) << (a != b) << (b <= a) << ' ' << static_cast<double>(b) << '\n'; Rational h; for (int i = 1; i <= 10; ++i) h += Rational(1, i); std::cout << h << '\n'; try { a / Rational(0); } catch (const std::domain_error& e) { std::cout << e.what() << '\n'; } }
