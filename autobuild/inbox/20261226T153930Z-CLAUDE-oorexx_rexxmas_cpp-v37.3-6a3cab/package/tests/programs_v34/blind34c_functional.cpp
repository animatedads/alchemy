#include <iostream>
#include <functional>
#include <string>
#include <vector>
#include <numeric>
#include <map>
template<class F, class G> auto compose(F f, G g) { return [=](auto x) { return f(g(x)); }; } auto adder(int n) { return [n](int x) { return x + n; }; } template<class F> auto curry(F f) { return [f](int a) { return [f, a](int b) { return f(a, b); }; }; }
template<class T, class F> auto foldl(const std::vector<T>& v, F f, T z) { for (const auto& x : v) z = f(z, x); return z; }
struct Memo { std::map<int, long> c; std::function<long(Memo&, int)> f; long operator()(int n) { auto it = c.find(n); if (it != c.end()) return it->second; long r = f(*this, n); c[n] = r; return r; } };
int main() { auto h = compose(adder(3), [](int x) { return x * 2; }); std::cout << h(5) << ' ' << compose([](std::string s) { return s + "!"; }, [](int n) { return std::to_string(n); })(42) << ' ' << curry([](int a, int b) { return a * 10 + b; })(4)(2) << '\n'; std::vector<std::function<int(int)>> fs{adder(1), adder(10), [](int x) { return -x; }}; int v = 1; for (auto& f : fs) v = f(v); std::cout << v << ' ' << foldl(std::vector<int>{1, 2, 3, 4}, [](int a, int b) { return a * b; }, 1) << ' ' << foldl<std::string>({"a", "b"}, std::plus<>(), "") << '\n'; Memo m{{}, [](Memo& self, int n) -> long { return n < 2 ? n : self(n - 1) + self(n - 2); }}; std::cout << m(50) << ' ' << m.c.size() << '\n'; int count = 0; auto tick = [&count, step = 2]() mutable { count += step++; return count; }; tick(); tick(); std::cout << tick() << count << ' ' << [](auto... xs) { return (xs + ... + 0); }(1, 2, 3) << '\n'; int (*fp)(int, int) = [](int a, int b) { return a - b; }; std::cout << fp(5, 3) << '\n'; }
