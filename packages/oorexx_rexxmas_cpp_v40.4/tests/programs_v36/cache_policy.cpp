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
struct Stats { unsigned hit = 0, miss = 0; double rate() const { return hit + miss ? 100.0 * hit / (hit + miss) : 0.0; } };
template <class K> struct Fifo { std::deque<K> q; void touch(const K&) {} void add(const K& k) { q.push_back(k); } K victim() { K k = q.front(); q.pop_front(); return k; } static constexpr const char* name = "fifo"; };
template <class K> struct LruP { std::list<K> l; void touch(const K& k) { l.remove(k); l.push_back(k); } void add(const K& k) { l.push_back(k); } K victim() { K k = l.front(); l.pop_front(); return k; } static constexpr const char* name = "lru"; };
template <class K, class V, template <class> class Policy> class Cache { std::unordered_map<K, V> m; Policy<K> p; std::size_t cap; Stats st; public: explicit Cache(std::size_t c) : cap(c) {} template <class F> V get(const K& k, F make) { if (auto it = m.find(k); it != m.end()) { ++st.hit; p.touch(k); return it->second; } ++st.miss; if (m.size() == cap) m.erase(p.victim()); V v = make(k); m.emplace(k, v); p.add(k); return v; } const Stats& stats() const { return st; } };
template <template <class> class P> void run() { Cache<int, int, P> c(3); int made = 0; for (int k : {1, 2, 3, 1, 4, 1, 5, 2, 1, 3}) c.get(k, [&made](int x) { ++made; return x * x; }); std::cout << P<int>::name << ' ' << made << ' ' << c.stats().hit << '/' << c.stats().miss << ' ' << c.stats().rate() << "%; "; }
int main() { run<Fifo>(); run<LruP>(); std::cout << '\n'; }
