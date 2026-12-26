#include <iostream>
#include <utility>
#include <deque>
#include <string>
#include <vector>
#include <iterator>
#include <algorithm>
#include <memory>
#include <type_traits>
template <class T, class Cont = std::deque<T>> class Queue { Cont c; public: using value_type = T; using size_type = typename Cont::size_type; template <class U = T> std::enable_if_t<std::is_convertible_v<U, T>> push(U&& u) { c.emplace_back(std::forward<U>(u)); } T pop() { T t = std::move(c.front()); c.pop_front(); return t; } size_type size() const noexcept { return c.size(); } auto begin() const { return c.cbegin(); } auto end() const { return c.cend(); } bool operator==(const Queue&) const = default; };
template <class It, class Out, class F> Out chunk(It b, It e, std::ptrdiff_t n, Out o, F f) { while (b != e) { auto m = std::distance(b, e) < n ? e : std::next(b, n); *o++ = f(b, m); b = m; } return o; }
struct Tracker { static inline int live = 0; int id; explicit Tracker(int i) : id(i) { ++live; } Tracker(Tracker&& o) noexcept : id(std::exchange(o.id, -1)) { ++live; } Tracker& operator=(Tracker&&) = default; ~Tracker() { --live; } };
int main() { Queue<std::string> q; q.push("a"); std::string s = "bb"; q.push(s); q.push(std::string("ccc")); Queue<std::string> r = q; std::cout << (r == q) << q.pop() << (r == q) << q.size() << s; for (const auto& x : r) std::cout << ' ' << x; std::cout << '\n'; std::vector<int> v{1, 2, 3, 4, 5, 6, 7}, sums; chunk(v.begin(), v.end(), 3, std::back_inserter(sums), [](auto a, auto b) { int t = 0; for (; a != b; ++a) t += *a; return t; }); for (int x : sums) std::cout << x << ' '; { Queue<Tracker> t; t.push(Tracker(1)); t.push(Tracker(2)); Tracker k = t.pop(); std::cout << Tracker::live << k.id; } std::cout << Tracker::live << '\n'; }
