#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <numeric>
#include <sstream>
#include <iomanip>
#include <optional>
#include <array>
#include <queue>
#include <stack>
#include <deque>
#include <list>
#include <unordered_map>
#include <unordered_set>
#include <variant>
#include <tuple>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <cassert>
#include <climits>
#include <chrono>
#include <bitset>
#include <cstddef>
#include <cstdio>
#include <compare>
template <class T> class Seq { std::vector<T> v; public: explicit Seq(std::vector<T> x) : v(std::move(x)) {} template <class F> auto map(F f) const { using R = std::decay_t<decltype(f(v.front()))>; std::vector<R> r; r.reserve(v.size()); for (const auto& x : v) r.push_back(f(x)); return Seq<R>(std::move(r)); } template <class P> Seq filter(P p) const { std::vector<T> r; std::copy_if(v.begin(), v.end(), std::back_inserter(r), p); return Seq(std::move(r)); } template <class A, class F> A fold(A a, F f) const { for (const auto& x : v) a = f(std::move(a), x); return a; } template <class K> auto group(K k) const { std::map<std::decay_t<decltype(k(v.front()))>, std::vector<T>> m; for (const auto& x : v) m[k(x)].push_back(x); return m; } Seq sorted() const { auto c = v; std::sort(c.begin(), c.end()); return Seq(std::move(c)); } const std::vector<T>& get() const { return v; } };
template <class T> Seq(std::vector<T>) -> Seq<T>;
int main() { Seq s(std::vector<std::string>{"pear", "fig", "apple", "kiwi", "date", "plum"}); auto up = s.filter([](const std::string& x) { return x.size() == 4; }).map([](std::string x) { x[0] = static_cast<char>(std::toupper(x[0])); return x; }).sorted(); for (const auto& x : up.get()) std::cout << x << ' '; std::cout << s.map([](const auto& x) { return x.size(); }).fold(0.5, [](double a, std::size_t n) { return a + static_cast<double>(n); }) << ' '; for (const auto& [k, g] : s.group([](const std::string& x) { return x.size(); })) { std::cout << k << ':'; for (std::size_t i = 0; i < g.size(); ++i) std::cout << (i ? "," : "") << g[i]; std::cout << ' '; } auto joined = s.fold(std::string(), [](std::string a, const std::string& b) { return a.empty() ? b : std::move(a) + '+' + b; }); std::cout << joined << '\n'; }
