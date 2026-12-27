#include <iostream>
#include <type_traits>
#include <vector>
#include <string>
template<typename T> std::string kind(const T&) { if constexpr (std::is_integral_v<T>) return "int"; else if constexpr (std::is_floating_point_v<T>) return "float"; else return "other"; }
template<typename... A> auto total(A... a) { return (a + ... + 0); }
template<typename T, typename... R> void show(const T& t, const R&... r) { std::cout << t; if constexpr (sizeof...(r) > 0) { std::cout << ", "; show(r...); } else std::cout << '\n'; }
template<int N> struct Fact { static constexpr long value = N * Fact<N - 1>::value; }; template<> struct Fact<0> { static constexpr long value = 1; };
template<class T, class = std::enable_if_t<std::is_arithmetic_v<T>>> T twice(T x) { return x * 2; }
template<class C> auto maxOf(const C& c) -> typename C::value_type { auto m = *c.begin(); for (const auto& x : c) if (x > m) m = x; return m; }
template<class T, std::size_t N> std::size_t len(const T (&)[N]) { return N; }
template<class F, class... A> decltype(auto) call(F&& f, A&&... a) { return std::forward<F>(f)(std::forward<A>(a)...); }
template<class T> struct Stack { std::vector<T> v; template<class U> void push(U&& u) { v.push_back(std::forward<U>(u)); } T pop() { T t = std::move(v.back()); v.pop_back(); return t; } bool empty() const { return v.empty(); } };
int main() {
  std::cout << kind(1) << kind(2.0f) << kind(std::string("x")) << kind('c') << ' ' << total(1, 2, 3) << ' ' << total(1.5, 2) << '\n';
  show(1, "two", 3.5, 'c'); std::cout << Fact<10>::value << ' ' << twice(2.5) << ' ' << maxOf(std::vector<int>{3, 9, 4}) << '\n';
  int arr[] = {1, 2, 3, 4}; std::cout << len(arr) << ' ' << len("abc") << ' ' << call([](int a, int b) { return a - b; }, 7, 2) << '\n';
  Stack<std::string> s; s.push("a"); s.push(std::string("b")); std::cout << s.pop() << s.pop() << s.empty() << '\n';
}
