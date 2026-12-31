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
#include <concepts>
#include <ranges>
#include <string_view>
#include <iterator>
struct P { std::string name; int age; std::string city; };
template <class T> class Query { std::vector<T> v; public: explicit Query(std::vector<T> x) : v(std::move(x)) {} template <class F> Query where(F f) && { std::erase_if(v, [&](const T& x) { return !f(x); }); return std::move(*this); } template <class M> Query order_by(M T::*m, bool desc = false) && { std::stable_sort(v.begin(), v.end(), [m, desc](const T& a, const T& b) { return desc ? b.*m < a.*m : a.*m < b.*m; }); return std::move(*this); } Query take(std::size_t n) && { if (v.size() > n) v.resize(n, T{}); return std::move(*this); } template <class M> std::vector<M> select(M T::*m) const& { std::vector<M> r; for (const auto& x : v) r.push_back(x.*m); return r; } template <class M> std::vector<M> select(M T::*m) && { std::vector<M> r; for (auto& x : v) r.push_back(std::move(x.*m)); return r; } };
template <class T> Query<T> from(std::vector<T> v) { return Query<T>(std::move(v)); }
int main() { std::vector<P> ps{{"Ann", 31, "Leeds"}, {"Bob", 25, "York"}, {"Cat", 41, "Leeds"}, {"Dan", 25, "Hull"}}; for (const auto& n : from(ps).where([](const P& p) { return p.age > 24; }).order_by(&P::age).take(3).select(&P::name)) std::cout << n << ' '; for (int a : from(ps).order_by(&P::city, true).select(&P::age)) std::cout << a << ' '; std::cout << ps.size() << ps[0].name << '\n'; }
