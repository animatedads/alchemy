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
template <class K, class V, class Hash = std::hash<K>> class Lru { using Entry = std::pair<const K, V>; using List = std::list<Entry>; List order; std::unordered_map<K, typename List::iterator, Hash> where; std::size_t cap; int hits_ = 0, misses_ = 0;
public: explicit Lru(std::size_t n) : cap(n) {} std::optional<V> get(const K& k) { auto it = where.find(k); if (it == where.end()) { ++misses_; return std::nullopt; } ++hits_; order.splice(order.begin(), order, it->second); return it->second->second; }
    template <class U> void put(const K& k, U&& v) { if (auto it = where.find(k); it != where.end()) { it->second->second = std::forward<U>(v); order.splice(order.begin(), order, it->second); return; } if (order.size() == cap) { where.erase(order.back().first); order.pop_back(); } order.emplace_front(k, std::forward<U>(v)); where[k] = order.begin(); }
    template <class F> void each(F f) const { for (const auto& [k, v] : order) f(k, v); } auto stats() const { return std::pair{hits_, misses_}; } };
template <class F> auto memo(F f, std::size_t n) { return [cache = Lru<int, long>(n), f](int x) mutable { if (auto v = cache.get(x)) return *v; long r = f(x); cache.put(x, r); return r; }; }
int main() { Lru<std::string, int> c(2); c.put("a", 1); c.put("b", 2); c.get("a"); c.put("c", 3); std::cout << c.get("b").value_or(-1) << c.get("a").value_or(-1) << ' '; c.put("c", 9); c.each([](const std::string& k, int v) { std::cout << k << v << ' '; }); auto [h, m] = c.stats(); std::cout << h << '/' << m << ' '; int calls = 0; auto sq = memo([&calls](int x) { ++calls; return long(x) * x; }, 3); for (int x : {4, 5, 4, 6, 7, 5, 4}) std::cout << sq(x) << ','; std::cout << calls << '\n'; }
