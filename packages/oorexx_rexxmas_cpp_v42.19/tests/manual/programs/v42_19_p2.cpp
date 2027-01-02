// type erasure: own function, any, poly value, visitor table
#include <any>
#include <array>
#include <cstddef>
#include <functional>
#include <iostream>
#include <map>
#include <memory>
#include <new>
#include <stdexcept>
#include <string>
#include <type_traits>
#include <typeindex>
#include <utility>
#include <vector>
template <class S> class Fn; template <class R, class... A> class Fn<R(A...)> { struct Base { virtual ~Base() = default; virtual R call(A... a) = 0; virtual std::unique_ptr<Base> clone() const = 0; }; template <class F> struct Holder final : Base { F f; explicit Holder(F g) : f(std::move(g)) {} R call(A... a) override { return std::invoke(f, std::forward<A>(a)...); } std::unique_ptr<Base> clone() const override { return std::make_unique<Holder>(f); } }; std::unique_ptr<Base> p_;
public: Fn() = default; template <class F, class = std::enable_if_t<!std::is_same_v<std::decay_t<F>, Fn>>> Fn(F&& f) : p_(std::make_unique<Holder<std::decay_t<F>>>(std::forward<F>(f))) {} Fn(const Fn& o) : p_(o.p_ ? o.p_->clone() : nullptr) {} Fn(Fn&&) noexcept = default; Fn& operator=(Fn o) noexcept { std::swap(p_, o.p_); return *this; } explicit operator bool() const noexcept { return p_ != nullptr; } R operator()(A... a) const { if (!p_) throw std::bad_function_call(); return p_->call(std::forward<A>(a)...); } };
void draw(int x, std::ostream& o, int d) { o << std::string(d, ' ') << x << '\n'; } void draw(const std::string& s, std::ostream& o, int d) { o << std::string(d, ' ') << '"' << s << "\"\n"; } 
class Drawable { struct VTable { void (*draw)(const void*, std::ostream&, int); void (*copy)(const void*, void*); void (*move)(void*, void*) noexcept; void (*kill)(void*) noexcept; std::size_t size; }; template <class T> static constexpr VTable table{[](const void* p, std::ostream& o, int d) { draw(*static_cast<const T*>(p), o, d); }, [](const void* a, void* b) { ::new (b) T(*static_cast<const T*>(a)); }, [](void* a, void* b) noexcept { ::new (b) T(std::move(*static_cast<T*>(a))); }, [](void* p) noexcept { static_cast<T*>(p)->~T(); }, sizeof(T)}; const VTable* v_; alignas(std::max_align_t) std::byte buf_[64];
public: template <class T> requires(!std::is_same_v<T, Drawable>) Drawable(T t) : v_(&table<T>) { static_assert(sizeof(T) <= sizeof buf_); ::new (static_cast<void*>(buf_)) T(std::move(t)); } Drawable(const Drawable& o) : v_(o.v_) { v_->copy(o.buf_, buf_); } Drawable(Drawable&& o) noexcept : v_(o.v_) { v_->move(o.buf_, buf_); } Drawable& operator=(const Drawable& o) { if (this != &o) { v_->kill(buf_); v_ = o.v_; v_->copy(o.buf_, buf_); } return *this; } ~Drawable() { v_->kill(buf_); } friend void draw(const Drawable& d, std::ostream& o, int depth) { d.v_->draw(d.buf_, o, depth); } };
using Doc = std::vector<Drawable>; void draw(const Doc& x, std::ostream& o, int d) { o << std::string(d, ' ') << "<doc>\n"; for (auto& e : x) draw(e, o, d + 2); o << std::string(d, ' ') << "</doc>\n"; } struct Box { int w, h; }; void draw(const Box& b, std::ostream& o, int d) { o << std::string(d, ' ') << b.w << 'x' << b.h << '\n'; }
struct Counter { int n = 0; int operator()(int k) { return n += k; } }; int twice(int x) { return 2 * x; } struct Acc { int base; int add(int x) const { return base + x; } };
std::string describe(const std::any& a) { static const std::map<std::type_index, std::string (*)(const std::any&)> t{{typeid(int), [](const std::any& x) { return "int " + std::to_string(std::any_cast<int>(x)); }}, {typeid(std::string), [](const std::any& x) { return "str " + std::any_cast<const std::string&>(x); }}, {typeid(Box), [](const std::any& x) { auto b = std::any_cast<Box>(x); return "box " + std::to_string(b.w * b.h); }}}; if (!a.has_value()) return "empty"; auto it = t.find(a.type()); return it == t.end() ? "unknown" : it->second(a); }
int main() {
  Fn<int(int)> f = twice, g = Counter{}, e; std::cout << f(21) << g(5) << g(5); Fn<int(int)> h = g; std::cout << ' ' << h(1) << g(1) << bool(e) << bool(h) << ' '; f = [s = std::string("abc")](int i) { return int(s[i]); }; std::cout << f(1); f = std::move(h); std::cout << f(1) << bool(h) << '\n'; try { e(1); } catch (const std::bad_function_call&) { std::cout << "empty call\n"; } Acc a{10}; Fn<int(const Acc&, int)> m = &Acc::add; std::cout << m(a, 5) << '\n';
  Doc d; d.emplace_back(0); d.emplace_back(std::string("text")); d.push_back(Box{2, 3}); d.push_back(d); d[0] = std::string("new"); draw(d, std::cout, 0); Drawable x = d[3], y = std::move(x); y = d[1]; draw(y, std::cout, 1);
  std::vector<std::any> v{1, std::string("s"), Box{4, 5}, 2.5, {}}; for (auto& z : v) std::cout << describe(z) << ';'; v[0] = std::string("moved"); std::cout << describe(v[0]) << (std::any_cast<int>(&v[0]) == nullptr) << '\n'; try { (void)std::any_cast<long>(v[2]); } catch (const std::bad_any_cast& b) { std::cout << b.what() << '\n'; } }
