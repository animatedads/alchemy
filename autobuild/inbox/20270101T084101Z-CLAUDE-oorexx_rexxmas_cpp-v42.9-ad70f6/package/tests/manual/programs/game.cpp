#include <iostream>
#include <vector>
#include <string>
#include <memory>
#include <functional>
#include <map>
#include <ranges>
#include <concepts>
#include <exception>
#include <iomanip>
using std::cout;
template<class T> concept Shape = requires(const T t) { { t.area() } -> std::convertible_to<double>; { t.name() } -> std::same_as<std::string>; };
struct Circle { double r; double area() const { return 3.14159265 * r * r; } std::string name() const { return "circle"; } };
struct Rect { double w, h; double area() const { return w * h; } std::string name() const { return "rect"; } };
class AnyShape {
  struct Base { virtual double area() const = 0; virtual std::string name() const = 0; virtual std::unique_ptr<Base> clone() const = 0; virtual ~Base() = default; };
  template<Shape S> struct Model : Base { S s; Model(S x) : s(std::move(x)) {} double area() const override { return s.area(); } std::string name() const override { return s.name(); } std::unique_ptr<Base> clone() const override { return std::make_unique<Model>(s); } };
  std::unique_ptr<Base> p;
public:
  template<Shape S> AnyShape(S s) : p(std::make_unique<Model<S>>(std::move(s))) {}
  AnyShape(const AnyShape& o) : p(o.p->clone()) {}
  AnyShape(AnyShape&&) noexcept = default;
  AnyShape& operator=(AnyShape o) { p.swap(o.p); return *this; }
  double area() const { return p->area(); }
  std::string name() const { return p->name(); }
};
template<class E> class Signal { std::map<int, std::function<void(const E&)>> subs; int next = 0;
public: int on(std::function<void(const E&)> f) { subs[++next] = std::move(f); return next; } void off(int id) { subs.erase(id); } void emit(const E& e) const { for (auto& [id, f] : subs) f(e); } };
struct Guard { std::string n; Guard(std::string s) : n(s) { cout << "+" << n << ' '; } ~Guard() { cout << "-" << n << ' '; } };
struct Boom : std::exception { const char* what() const noexcept override { return "boom"; } };
void deep(int n) { Guard g("g" + std::to_string(n)); if (n == 0) throw Boom(); deep(n - 1); }
int main() {
  std::vector<AnyShape> v{Circle{1}, Rect{2, 3}, Circle{0.5}};
  auto w = v; w[0] = Rect{1, 1};
  for (auto& s : v) cout << s.name() << ' ' << std::fixed << std::setprecision(3) << s.area() << '\n';
  for (const auto& s : w | std::views::filter([](const AnyShape& s) { return s.area() >= 1; })) cout << s.name() << ';';
  cout << '\n';
  Signal<std::string> sig; int total = 0;
  auto a = sig.on([&](const std::string& m) { total += m.size(); });
  sig.on([](auto& m) { cout << "got " << m << '\n'; });
  sig.emit("hello"); sig.off(a); sig.emit("bye");
  cout << total << '\n';
  try { deep(3); } catch (const std::exception& e) { cout << "| " << e.what() << '\n'; }
  std::exception_ptr ep;
  try { try { throw std::runtime_error("inner"); } catch (...) { std::throw_with_nested(std::logic_error("outer")); } }
  catch (...) { ep = std::current_exception(); }
  try { std::rethrow_exception(ep); }
  catch (const std::logic_error& e) { cout << e.what(); try { std::rethrow_if_nested(e); } catch (const std::runtime_error& r) { cout << '>' << r.what(); } }
  cout << '\n';
}
