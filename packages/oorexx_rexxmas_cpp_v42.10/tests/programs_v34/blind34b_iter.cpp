#include <iostream>
#include <iterator>
#include <vector>
#include <algorithm>
#include <numeric>
class Range { int a, b, s; public: struct Iter { using iterator_category = std::input_iterator_tag; using value_type = int; using difference_type = std::ptrdiff_t; using pointer = const int*; using reference = int; int v, s; int operator*() const { return v; } Iter& operator++() { v += s; return *this; } bool operator!=(const Iter& o) const { return s > 0 ? v < o.v : v > o.v; } bool operator==(const Iter& o) const { return !(*this != o); } };
  Range(int x, int y, int st = 1) : a(x), b(y), s(st) {} Iter begin() const { return {a, s}; } Iter end() const { return {b, s}; } };
template<class F> class Gen { F f; int n; public: Gen(F g, int k) : f(g), n(k) {} auto collect() { std::vector<decltype(f(0))> v; for (int i = 0; i < n; ++i) v.push_back(f(i)); return v; } };
template<class C, class P> auto filter(const C& c, P p) { C out; std::copy_if(std::begin(c), std::end(c), std::back_inserter(out), p); return out; }
template<class C, class F> auto mapped(const C& c, F f) { std::vector<std::decay_t<decltype(f(*std::begin(c)))>> out; for (auto&& x : c) out.push_back(f(x)); return out; }
int main() { for (int i : Range(0, 10, 3)) std::cout << i << ' '; for (int i : Range(5, 0, -2)) std::cout << i << ' '; std::cout << '\n'; Gen g([](int i) { return i * 0.5; }, 4); for (double d : g.collect()) std::cout << d << ' '; std::cout << '\n'; std::vector<int> v{1, 2, 3, 4, 5, 6}; auto e = filter(v, [](int x) { return x % 2 == 0; }); for (int x : e) std::cout << x; for (auto& s : mapped(e, [](int x) { return std::string(x, '*'); })) std::cout << ' ' << s; std::cout << '\n'; std::cout << std::accumulate(std::next(v.begin()), std::prev(v.end()), 0) << ' ' << std::distance(v.begin(), std::find(v.begin(), v.end(), 4)) << '\n'; }
