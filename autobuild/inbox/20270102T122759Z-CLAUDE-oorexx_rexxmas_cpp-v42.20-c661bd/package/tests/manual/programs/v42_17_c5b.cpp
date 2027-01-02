// compile-time: type lists, expression templates, CRTP, concepts, tag dispatch
#include <concepts>
#include <functional>
#include <iostream>
#include <string>
#include <tuple>
#include <type_traits>
#include <utility>
#include <vector>
template <class... T> struct List { static constexpr std::size_t size = sizeof...(T); };
template <class L, class T> struct push; template <class... A, class T> struct push<List<A...>, T> { using type = List<A..., T>; };
template <class H, class L> struct pre; template <class H, class... X> struct pre<H, List<X...>> { using type = List<H, X...>; }; template <class L, template <class> class P> struct filter; template <template <class> class P> struct filter<List<>, P> { using type = List<>; };
template <class H, class... R, template <class> class P> struct filter<List<H, R...>, P> { using rest = typename filter<List<R...>, P>::type; using type = typename std::conditional_t<P<H>::value, pre<H, rest>, std::type_identity<rest>>::type; };
template <class T, class L> struct index_of; template <class T, class... R> struct index_of<T, List<T, R...>> : std::integral_constant<int, 0> {}; template <class T, class H, class... R> struct index_of<T, List<H, R...>> : std::integral_constant<int, 1 + index_of<T, List<R...>>::value> {};
template <class E> struct Expr { const E& self() const { return static_cast<const E&>(*this); } };
struct Vec : Expr<Vec> { std::vector<double> d; Vec(std::initializer_list<double> l) : d(l) {} template <class E> Vec(const Expr<E>& e) { for (std::size_t i = 0; i < e.self().size(); ++i) d.push_back(e.self()[i]); } double operator[](std::size_t i) const { return d[i]; } std::size_t size() const { return d.size(); } };
template <class L, class R, class Op> struct Bin : Expr<Bin<L, R, Op>> { const L& l; const R& r; Bin(const L& a, const R& b) : l(a), r(b) {} double operator[](std::size_t i) const { return Op{}(l[i], r[i]); } std::size_t size() const { return l.size(); } };
template <class L, class R> auto operator+(const Expr<L>& a, const Expr<R>& b) { return Bin<L, R, std::plus<>>(a.self(), b.self()); } template <class L, class R> auto operator*(const Expr<L>& a, const Expr<R>& b) { return Bin<L, R, std::multiplies<>>(a.self(), b.self()); }
template <class D> struct Countable { static inline int n = 0; Countable() { ++n; } Countable(const Countable&) { ++n; } ~Countable() { --n; } }; struct A : Countable<A> {}; struct B : Countable<B> {};
template <class T> concept Shape = requires(const T& t) { { t.area() } -> std::convertible_to<double>; { T::name } -> std::convertible_to<std::string>; };
struct Sq { double s; static constexpr const char* name = "sq"; double area() const { return s * s; } }; struct Blob { int area; };
template <Shape S> std::string show(const S& s) { return std::string(S::name) + "=" + std::to_string(s.area()).substr(0, 4); } std::string show(...) { return "no shape"; }
template <class F, class... T> constexpr auto compose(F f, T... r) { if constexpr (sizeof...(r) == 0) return f; else return [=](auto&&... a) { return f(compose(r...)(std::forward<decltype(a)>(a)...)); }; }
template <class Tuple, class F, std::size_t... I> void each(Tuple&& t, F&& f, std::index_sequence<I...>) { (f(I, std::get<I>(std::forward<Tuple>(t))), ...); }
template <auto V> struct Const { static constexpr auto value = V; }; template <int... N> constexpr int sum = (0 + ... + N); template <unsigned N> struct Fib : std::integral_constant<unsigned, Fib<N - 1>::value + Fib<N - 2>::value> {}; template <> struct Fib<0> : std::integral_constant<unsigned, 0> {}; template <> struct Fib<1> : std::integral_constant<unsigned, 1> {};
template <class T> constexpr const char* kind() { if constexpr (std::is_pointer_v<T>) return "ptr"; else if constexpr (std::is_integral_v<T>) return std::is_signed_v<T> ? "int" : "uint"; else return "other"; }
int main() {
  using L = List<int, double, char, float, long>; using I = filter<L, std::is_integral>::type; std::cout << L::size << I::size << std::is_same_v<I, List<int, char, long>> << index_of<float, L>::value << push<I, void>::type::size << '\n';
  Vec a{1, 2, 3}, b{4, 5, 6}; Vec c = a + b * a; for (double x : c.d) std::cout << x << ' '; std::cout << (a + a)[2] << '\n'; { A x, y; B z; A w = x; std::cout << Countable<A>::n << Countable<B>::n; } std::cout << A::n << B::n << '\n';
  std::cout << show(Sq{1.5}) << ' ' << show(Blob{1}) << Shape<Sq> << Shape<Blob> << Shape<int> << '\n'; auto f = compose([](int x) { return x + 1; }, [](int x) { return x * 10; }, [](auto x, auto y) { return x - y; }); std::cout << f(7, 3) << '\n';
  each(std::tuple{1, "two", 3.5}, [](std::size_t i, const auto& v) { std::cout << i << '=' << v << ' '; }, std::make_index_sequence<3>{}); std::cout << Const<7>::value << sum<1, 2, 3> << sum<> << Fib<20>::value << kind<int*>() << kind<unsigned>() << kind<short>() << kind<Sq>() << '\n';
}
