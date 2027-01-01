// class conversions, ref-counted rope, operators with mixed types
#include <functional>
#include <iostream>
#include <memory>
#include <sstream>
#include <string>
#include <vector>
namespace money {
class Rate; 
class Amount { long p_; public: explicit constexpr Amount(long p = 0) : p_(p) {} constexpr long pence() const { return p_; } Amount& operator+=(const Amount& o) { p_ += o.p_; return *this; } Amount& operator*=(double k) { p_ = long(p_ * k + (p_ < 0 ? -0.5 : 0.5)); return *this; } Amount& operator*=(const Rate& r); Amount& operator=(long p) { p_ = p; return *this; } friend auto operator<=>(const Amount&, const Amount&) = default; friend std::ostream& operator<<(std::ostream& o, const Amount& a) { return o << a.p_ / 100 << '.' << char('0' + a.p_ / 10 % 10) << char('0' + a.p_ % 10); } };
class Rate { double r_; public: explicit Rate(double r) : r_(r) {} double value() const { return r_; } operator Amount() const { return Amount(long(r_ * 100)); } };
Amount& Amount::operator*=(const Rate& r) { return *this *= 1 + r.value() / 100; }
struct Invoice { Amount net; std::string to; Invoice(const Amount& a, std::string t) : net(a), to(std::move(t)) {} };
inline std::string show(const Amount& a) { std::ostringstream o; o << a; return o.str(); }
}
struct Node { std::string s; std::shared_ptr<const Node> l, r; std::size_t n; explicit Node(std::string t) : s(std::move(t)), n(s.size()) {} Node(std::shared_ptr<const Node> a, std::shared_ptr<const Node> b) : l(std::move(a)), r(std::move(b)), n(l->n + r->n) {} char at(std::size_t i) const { return l ? i < l->n ? l->at(i) : r->at(i - l->n) : s[i]; } void each(const std::function<void(const std::string&)>& f) const { if (l) { l->each(f); r->each(f); } else f(s); } };
class Rope { std::shared_ptr<const Node> n_; public: Rope(const char* s) : n_(std::make_shared<Node>(s)) {} Rope(std::shared_ptr<const Node> n) : n_(std::move(n)) {} friend Rope operator+(const Rope& a, const Rope& b) { return Rope(std::make_shared<Node>(a.n_, b.n_)); } char operator[](std::size_t i) const { return n_->at(i); } std::size_t size() const { return n_->n; } long uses() const { return n_.use_count(); } std::string str() const { std::string o; n_->each([&o](const std::string& s) { o += s; }); return o; } };
int main() {
  using namespace money;
  Amount a(1999), b = a; b *= Rate(20); a *= 0.5; std::cout << a << ' ' << b << ' ' << (a < b) << '\n'; b = 7; a = b; std::cout << a << b << '\n';
  Invoice i(Rate(12.5), "Ann"), j{Rate(3), "Bob"}; std::cout << i.net << i.to << j.net << show(Rate(0.25)) << '\n';
  Rope r = "hello"; Rope s = r + ", " + "world"; Rope t = s + s; std::cout << t.size() << t[7] << t.str() << r.uses() << s.uses() << '\n';
  std::vector<std::function<Amount(Amount)>> steps; auto log = std::make_shared<std::vector<std::string>>();
  for (double k : {1.1, 2.0, 0.25}) steps.emplace_back([k, log](Amount x) { x *= k; log->push_back(show(x)); return x; });
  Amount x(1000); for (auto& f : steps) x = f(x); std::cout << x << ' ' << log.use_count(); steps.erase(steps.begin()); std::cout << log.use_count(); steps.clear(); std::cout << log.use_count() << ' '; for (auto& l : *log) std::cout << l << ' '; std::cout << '\n';
}
