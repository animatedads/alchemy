#include <iostream>
#include <string>
#include <iomanip>
#include <sstream>
#include <vector>
#include <numeric>
#include <cstdint>
class Money { std::int64_t c; public: constexpr explicit Money(std::int64_t cents = 0) : c(cents) {} static Money parse(const std::string& s) { auto dot = s.find('.'); std::int64_t whole = std::stoll(s.substr(0, dot)), frac = 0; if (dot != std::string::npos) { std::string f = s.substr(dot + 1); f.resize(2, '0'); frac = std::stoll(f); } return Money(whole * 100 + (whole < 0 || s[0] == '-' ? -frac : frac)); } Money operator+(Money o) const { return Money(c + o.c); } Money operator-(Money o) const { return Money(c - o.c); } Money operator*(double k) const { double v = c * k; return Money(static_cast<std::int64_t>(v < 0 ? v - 0.5 : v + 0.5)); } friend Money operator*(double k, Money m) { return m * k; } auto operator<=>(const Money&) const = default; std::vector<Money> split(int n) const { std::vector<Money> v(n, Money(c / n)); for (int i = 0; i < c % n; ++i) v[i] = v[i] + Money(1); return v; } friend std::ostream& operator<<(std::ostream& os, Money m) { std::int64_t a = m.c < 0 ? -m.c : m.c; std::ostringstream t; t << (m.c < 0 ? "-" : "") << a / 100 << '.' << std::setw(2) << std::setfill('0') << a % 100; return os << t.str(); } };
int main() { Money a = Money::parse("12.5"), b = Money::parse("3.07"), z = Money::parse("-0.75"); std::cout << a + b << ' ' << a - b << ' ' << b - a << ' ' << z << ' ' << a * 0.175 << ' ' << 2 * b << '\n'; for (auto m : Money(1000).split(3)) std::cout << m << ' '; auto parts = Money(1001).split(4); std::cout << std::accumulate(parts.begin(), parts.end(), Money()) << (a > b) << (a == Money(1250)) << '\n'; std::cout << std::setw(8) << 1 << std::setw(8) << std::string("x") << '\n'; }
