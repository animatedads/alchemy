// typelist metaprogramming, policies, CRTP mixins, tuples
#include <algorithm>
#include <array>
#include <concepts>
#include <cstring>
#include <functional>
#include <iostream>
#include <string>
#include <tuple>
#include <type_traits>
#include <utility>
#include <vector>
template <class... Ts> struct List { static constexpr std::size_t size = sizeof...(Ts); };
template <class L, template <class> class F> struct Map; template <class... Ts, template <class> class F> struct Map<List<Ts...>, F> { using type = List<typename F<Ts>::type...>; };
template <class L, template <class> class P> struct Filter; template <template <class> class P> struct Filter<List<>, P> { using type = List<>; };
template <class A, class B> struct Cat; template <class... A, class... B> struct Cat<List<A...>, List<B...>> { using type = List<A..., B...>; };
template <class T, class... Ts, template <class> class P> struct Filter<List<T, Ts...>, P> { using type = typename Cat<std::conditional_t<P<T>::value, List<T>, List<>>, typename Filter<List<Ts...>, P>::type>::type; };
template <class T, class L> struct IndexOf; template <class T, class... Ts> struct IndexOf<T, List<T, Ts...>> { static constexpr int value = 0; }; template <class T, class U, class... Ts> struct IndexOf<T, List<U, Ts...>> { static constexpr int value = 1 + IndexOf<T, List<Ts...>>::value; };
using All = List<int, double, char, std::string, float>; using Nums = Filter<All, std::is_arithmetic>::type; using Ptrs = Map<Nums, std::add_pointer>::type;
static_assert(Nums::size == 4 && IndexOf<char, All>::value == 2 && std::is_same_v<Ptrs, List<int*, double*, char*, float*>>);
template <class D> struct Comparable { friend bool operator>(const D& a, const D& b) { return b < a; } friend bool operator<=(const D& a, const D& b) { return !(b < a); } }; template <class D> struct Printable { void print(std::ostream& o = std::cout) const { static_cast<const D&>(*this).write(o); } };
struct Version : Comparable<Version>, Printable<Version> { int a, b; Version(int x, int y) : a(x), b(y) {} friend bool operator<(const Version& l, const Version& r) { return std::tie(l.a, l.b) < std::tie(r.a, r.b); } void write(std::ostream& o) const { o << a << '.' << b; } };
template <std::size_t N> struct Fixed { char s[N]{}; constexpr Fixed(const char (&t)[N]) { std::copy_n(t, N, s); } constexpr std::size_t size() const { return N - 1; } };
template <Fixed Name, class T> struct Field { static constexpr auto name = Name; using type = T; T value{}; };
template <class... Fs> struct Record { std::tuple<Fs...> f; template <std::size_t I = 0> void show() const { if constexpr (I < sizeof...(Fs)) { const auto& x = std::get<I>(f); std::cout << (I ? ", " : "{") << x.name.s << ':' << x.value; show<I + 1>(); } else std::cout << "}\n"; } template <class G> void each(G g) { std::apply([&](auto&... x) { (g(x.name.size(), x.value), ...); }, f); } };
template <class F, class... Bound> auto curry(F f, Bound... b) { if constexpr (std::invocable<F, Bound...>) return f(b...); else return [=](auto x) { return curry(f, b..., x); }; }

struct Loud { static void log(const std::string& s) { std::cout << "[" << s << "]"; } }; struct Quiet { static void log(const std::string&) {} };
template <class T, class Log = Quiet> class Stack : private Log { std::vector<T> v_; public: template <class... A> T& emplace(A&&... a) { Log::log("push"); return v_.emplace_back(std::forward<A>(a)...); } T pop() { Log::log("pop"); T t = std::move(v_.back()); v_.pop_back(); return t; } bool empty() const { return v_.empty(); } };
int main() {
  Version v{1, 9}, w{1, 10}; v.print(); std::cout << (v < w) << (v > w) << (v <= w) << '\n';
  Record<Field<"id", int>, Field<"name", std::string>, Field<"rate", double>> r; std::get<0>(r.f).value = 7; std::get<1>(r.f).value = "box"; r.show(); std::size_t n = 0; r.each([&](std::size_t k, auto& x) { n += k; if constexpr (std::is_arithmetic_v<std::remove_reference_t<decltype(x)>>) x += 1.5; }); r.show(); std::cout << n << '\n';
  auto add = [](int a, int b, int c) { return a * 100 + b * 10 + c; }; std::cout << curry(add)(1)(2)(3) << curry(add, 4)(5)(6) << '\n'; std::cout << '\n';
  Stack<std::string, Loud> s; s.emplace(3, 'x'); s.emplace("end"); while (!s.empty()) std::cout << s.pop(); Stack<std::pair<int, char>> q; q.emplace(1, 'a').first += 4; std::cout << q.pop().first << '\n';
}
