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
class Fraction {
    long long n, d;
    void norm() { if (d < 0) { n = -n; d = -d; } auto g = std::gcd(n < 0 ? -n : n, d); if (g > 1) { n /= g; d /= g; } }
public:
    Fraction(long long n = 0, long long d = 1) : n(n), d(d) { if (!d) throw std::domain_error("zero denominator"); norm(); }
    Fraction& operator+=(const Fraction& o) { n = n * o.d + o.n * d; d *= o.d; norm(); return *this; }
    Fraction& operator*=(const Fraction& o) { n *= o.n; d *= o.d; norm(); return *this; }
    Fraction operator-() const { return {-n, d}; }
    friend Fraction operator+(Fraction a, const Fraction& b) { return a += b; }
    friend Fraction operator*(Fraction a, const Fraction& b) { return a *= b; }
    friend bool operator==(const Fraction&, const Fraction&) = default;
    friend auto operator<=>(const Fraction& a, const Fraction& b) { return a.n * b.d <=> b.n * a.d; }
    explicit operator double() const { return double(n) / d; }
    friend std::ostream& operator<<(std::ostream& o, const Fraction& f) { o << f.n; if (f.d != 1) o << '/' << f.d; return o; }
};
int main() {
    Fraction h; for (int i = 1; i <= 10; ++i) h += Fraction(1, i);
    std::cout << h << ' ' << std::setprecision(8) << static_cast<double>(h) << '\n';
    std::vector<Fraction> v{{1, 2}, {-3, 4}, 2, {5, -7}}; std::sort(v.begin(), v.end());
    for (const auto& f : v) std::cout << f << ' '; std::cout << (v[0] < v[1]) << (Fraction(2, 4) == Fraction(1, 2)) << -v[0] * 4 << '\n';
    try { Fraction x(1, 0); } catch (const std::domain_error& e) { std::cout << e.what() << '\n'; }
}
