// templates: expression templates, static polymorphism, type erasure, SFINAE, scope guard, signal/slot
#include <cmath>
#include <cstddef>
#include <functional>
#include <iostream>
#include <memory>
#include <sstream>
#include <string>
#include <type_traits>
#include <typeindex>
#include <unordered_map>
#include <utility>
#include <vector>
template <class E> struct Expr { const E& self() const { return static_cast<const E&>(*this); } double operator[](std::size_t i) const { return self()[i]; } std::size_t size() const { return self().size(); } };
class Vec : public Expr<Vec> { std::vector<double> d_; public: static inline int copies = 0; Vec(std::initializer_list<double> l) : d_(l) {} template <class E> Vec(const Expr<E>& e) : d_(e.size()) { for (std::size_t i = 0; i < d_.size(); ++i) d_[i] = e[i]; } Vec(const Vec& o) : Expr<Vec>(), d_(o.d_) { ++copies; } double operator[](std::size_t i) const { return d_[i]; } double& operator[](std::size_t i) { return d_[i]; } std::size_t size() const { return d_.size(); } };
template <class L, class R, class Op> struct Bin : Expr<Bin<L, R, Op>> { const L& l; const R& r; Op op; Bin(const L& a, const R& b) : l(a), r(b) {} double operator[](std::size_t i) const { return op(l[i], r[i]); } std::size_t size() const { return l.size(); } };
template <class L, class R> auto operator+(const Expr<L>& a, const Expr<R>& b) { return Bin<L, R, std::plus<double>>(a.self(), b.self()); } template <class L, class R> auto operator*(const Expr<L>& a, const Expr<R>& b) { return Bin<L, R, std::multiplies<double>>(a.self(), b.self()); }
template <class, class = void> struct HasArea : std::false_type {}; template <class T> struct HasArea<T, std::void_t<decltype(std::declval<const T&>().area())>> : std::true_type {};
class Shape { struct Base { virtual ~Base() = default; virtual std::unique_ptr<Base> clone() const = 0; virtual double area() const = 0; virtual std::string name() const = 0; virtual const std::type_info& type() const = 0; }; template <class T> struct Model final : Base { T t; explicit Model(T x) : t(std::move(x)) {} std::unique_ptr<Base> clone() const override { return std::make_unique<Model>(t); } double area() const override { if constexpr (HasArea<T>::value) return t.area(); else return 0; } std::string name() const override { return t.name; } const std::type_info& type() const override { return typeid(T); } }; std::unique_ptr<Base> p_;
public: template <class T, class = std::enable_if_t<!std::is_same_v<std::decay_t<T>, Shape>>> Shape(T&& t) : p_(std::make_unique<Model<std::decay_t<T>>>(std::forward<T>(t))) {} Shape(const Shape& o) : p_(o.p_->clone()) {} Shape(Shape&&) noexcept = default; Shape& operator=(Shape o) noexcept { std::swap(p_, o.p_); return *this; } double area() const { return p_->area(); } std::string name() const { return p_->name(); } template <class T> T* as() { return p_->type() == typeid(T) ? &static_cast<Model<T>&>(*p_).t : nullptr; } };
struct Circle { double r; std::string name = "circle"; double area() const { return 3 * r * r; } }; struct Dot { std::string name = "dot"; };
template <class F> class [[nodiscard]] Guard { F f_; bool on_ = true; public: explicit Guard(F f) : f_(std::move(f)) {} Guard(const Guard&) = delete; ~Guard() { if (on_) f_(); } void dismiss() noexcept { on_ = false; } }; 
template <class... A> class Signal { struct Slots { std::vector<std::pair<int, std::function<void(A...)>>> v; int next = 0; }; std::shared_ptr<Slots> s_ = std::make_shared<Slots>(); public: class Conn { std::weak_ptr<Slots> w_; int id_ = -1; public: Conn() = default; Conn(std::weak_ptr<Slots> w, int i) : w_(std::move(w)), id_(i) {} Conn(Conn&& o) noexcept : w_(std::exchange(o.w_, {})), id_(o.id_) {} Conn& operator=(Conn&& o) noexcept { std::swap(w_, o.w_); std::swap(id_, o.id_); return *this; } ~Conn() { if (auto s = w_.lock()) std::erase_if(s->v, [this](auto& x) { return x.first == id_; }); } }; template <class F> [[nodiscard]] Conn on(F&& f) { int id = s_->next++; s_->v.emplace_back(id, std::forward<F>(f)); return {s_, id}; } void operator()(A... a) const { for (auto& [id, f] : s_->v) f(a...); } std::size_t size() const { return s_->v.size(); } };
struct Registry { std::unordered_map<std::type_index, std::shared_ptr<void>> m; template <class T, class... A> T& make(A&&... a) { auto p = std::make_shared<T>(T{std::forward<A>(a)...}); m[typeid(T)] = p; return *p; } template <class T> T* find() const { auto it = m.find(typeid(T)); return it == m.end() ? nullptr : static_cast<T*>(it->second.get()); } };
int main() {
  Vec a{1, 2, 3}, b{4, 5, 6}; Vec c = a + b * a + a; for (std::size_t i = 0; i < c.size(); ++i) std::cout << c[i] << ' '; std::cout << Vec::copies << '\n';
  std::vector<Shape> v; v.emplace_back(Circle{2}); v.push_back(Dot{}); v.push_back(v[0]); v[2].as<Circle>()->r = 1; v[1] = v[2]; for (auto& s : v) std::cout << s.name() << s.area() << ' '; std::cout << (v[0].as<Dot>() == nullptr) << HasArea<Dot>::value << '\n';
  std::ostringstream log; { Guard g([&] { log << "undo;"; }); Guard h([&] { log << "never;"; }); h.dismiss(); log << "work;"; } std::cout << log.str() << '\n';
  Signal<int, const std::string&> sig; int sum = 0; auto k = sig.on([&](int n, const std::string& s) { sum += n * int(s.size()); }); { auto t = sig.on([&](int n, auto&) { sum += 1000 * n; }); sig(2, "abc"); k = std::move(t); } sig(1, "zz"); std::cout << sum << sig.size() << '\n'; Registry r; r.make<Circle>(1.5).r += 1; r.make<int>(7); std::cout << r.find<Circle>()->r << *r.find<int>() << (r.find<Dot>() == nullptr) << '\n';
}
