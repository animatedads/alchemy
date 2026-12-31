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
class Range { int a, b, s; public: struct It { using value_type = int; using difference_type = std::ptrdiff_t; using iterator_category = std::input_iterator_tag; using pointer = const int*; using reference = int; int v, s; int operator*() const { return v; } It& operator++() { v += s; return *this; } It operator++(int) { It t = *this; ++*this; return t; } bool operator!=(const It& o) const { return v < o.v; } bool operator==(const It& o) const { return !(*this != o); } };
    Range(int a, int b, int s = 1) : a(a), b(b), s(s) {} It begin() const { return {a, s}; } It end() const { return {b, s}; } };
template <class R, class F> auto mapped(const R& r, F f) { std::vector<std::decay_t<decltype(f(*r.begin()))>> v; for (auto x : r) v.push_back(f(x)); return v; }
template <class... R> auto total(const R&... r) { return (0 + ... + std::accumulate(r.begin(), r.end(), 0)); }
int main() { for (int i : Range(0, 10, 3)) std::cout << i << ' '; auto sq = mapped(Range(1, 6), [](int x) { return x * x; }); auto st = mapped(Range(1, 4), [](int x) { return std::string(x, '*'); }); for (auto& s : st) std::cout << s << ' '; std::cout << sq.back() << ' ' << total(sq, Range(0, 5)) << '\n'; std::vector<int> c(Range(2, 5).begin(), Range(2, 5).end()); std::cout << c.size() << c[2] << '\n'; }
