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
template <class It> class Chunks { It b, e; std::size_t n; public: struct iterator { It cur, end; std::size_t n; std::vector<typename std::iterator_traits<It>::value_type> operator*() const { auto stop = cur; for (std::size_t i = 0; i < n && stop != end; ++i) ++stop; return {cur, stop}; } iterator& operator++() { for (std::size_t i = 0; i < n && cur != end; ++i) ++cur; return *this; } bool operator!=(const iterator& o) const { return cur != o.cur; } }; Chunks(It x, It y, std::size_t k) : b(x), e(y), n(k) {} iterator begin() const { return {b, e, n}; } iterator end() const { return {e, e, n}; } };
template <class C> auto chunks(const C& c, std::size_t n) { return Chunks<typename C::const_iterator>(c.begin(), c.end(), n); }
template <class F> class Gen { F f; int lo, hi; public: Gen(int a, int b, F g) : f(g), lo(a), hi(b) {} class iterator { const Gen* g; int i; public: iterator(const Gen* p, int k) : g(p), i(k) {} auto operator*() const { return g->f(i); } iterator& operator++() { ++i; return *this; } bool operator==(const iterator& o) const { return i == o.i; } bool operator!=(const iterator& o) const { return !(*this == o); } }; iterator begin() const { return {this, lo}; } iterator end() const { return {this, hi}; } };
int main() { std::vector<int> v(7); std::iota(v.begin(), v.end(), 1); for (const auto& c : chunks(v, 3)) std::cout << '[' << c.size() << ':' << std::accumulate(c.begin(), c.end(), 0) << ']'; std::list<char> l{'a', 'b', 'c'}; for (auto c : chunks(l, 2)) std::cout << std::string(c.begin(), c.end()) << ','; int t = 0; for (int x : Gen(1, 6, [](int i) { return i * i; })) t += x; std::cout << ' ' << t << '\n'; }
