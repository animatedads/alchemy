#include <iostream>
#include <vector>
#include <map>
#include <sstream>
#include <string>
class Poly { std::map<int, double, std::greater<int>> t; public: Poly() = default; Poly(std::initializer_list<std::pair<int, double>> l) { for (auto [e, c] : l) t[e] += c; clean(); } void clean() { for (auto it = t.begin(); it != t.end();) if (it->second == 0) it = t.erase(it); else ++it; }
  Poly operator+(const Poly& o) const { Poly r = *this; for (auto& [e, c] : o.t) r.t[e] += c; r.clean(); return r; } Poly operator*(const Poly& o) const { Poly r; for (auto& [e, c] : t) for (auto& [f, d] : o.t) r.t[e + f] += c * d; r.clean(); return r; } double operator()(double x) const { double s = 0; for (auto& [e, c] : t) { double p = 1; for (int i = 0; i < e; ++i) p *= x; s += c * p; } return s; } Poly d() const { Poly r; for (auto& [e, c] : t) if (e) r.t[e - 1] = c * e; return r; }
  std::string str() const { std::ostringstream o; bool first = true; for (auto& [e, c] : t) { if (!first) o << (c < 0 ? " - " : " + "); else if (c < 0) o << '-'; double a = c < 0 ? -c : c; if (a != 1 || !e) o << a; if (e) o << 'x'; if (e > 1) o << '^' << e; first = false; } return first ? "0" : o.str(); } };
int main() { Poly a{{2, 1}, {1, -3}, {0, 2}}, b{{1, 1}, {0, -1}}; std::cout << a.str() << " | " << (a + b).str() << " | " << (a * b).str() << " | " << a.d().str() << " | " << a(4) << " | " << (b * Poly{}).str() << '\n'; }
