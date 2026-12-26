#include <iostream>
#include <vector>
#include <string>
#include <algorithm>
class Big { std::vector<int> d; public: Big(unsigned long long v = 0) { do { d.push_back(v % 10); v /= 10; } while (v); }
  Big& operator*=(int k) { int c = 0; for (auto& x : d) { c += x * k; x = c % 10; c /= 10; } while (c) { d.push_back(c % 10); c /= 10; } return *this; }
  Big operator+(const Big& o) const { Big r; r.d.clear(); int c = 0; for (size_t i = 0; i < std::max(d.size(), o.d.size()) || c; ++i) { if (i < d.size()) c += d[i]; if (i < o.d.size()) c += o.d[i]; r.d.push_back(c % 10); c /= 10; } return r; }
  friend bool operator<(const Big& a, const Big& b) { if (a.d.size() != b.d.size()) return a.d.size() < b.d.size(); return std::lexicographical_compare(a.d.rbegin(), a.d.rend(), b.d.rbegin(), b.d.rend()); }
  std::string str() const { std::string s; for (auto it = d.rbegin(); it != d.rend(); ++it) s += char('0' + *it); return s; } };
std::ostream& operator<<(std::ostream& o, const Big& b) { return o << b.str(); }
int main() { Big f = 1; for (int i = 2; i <= 25; ++i) f *= i; std::cout << f << '\n'; Big a = 0, b = 1; for (int i = 0; i < 100; ++i) { Big t = a + b; a = b; b = t; } std::cout << a << ' ' << (a < b) << (b < a) << '\n'; }
