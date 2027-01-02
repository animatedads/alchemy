// ranges pipelines, projections, views over records
#include <algorithm>
#include <iomanip>
#include <iostream>
#include <iterator>
#include <map>
#include <numeric>
#include <ranges>
#include <set>
#include <sstream>
#include <string>
#include <vector>
namespace rv = std::views; namespace rg = std::ranges;
struct Sale { std::string shop; std::string item; int qty; double price; double total() const { return qty * price; } };
template <rg::input_range R> auto join(R&& r, std::string_view sep) { std::ostringstream o; bool first = true; for (auto&& x : r) { if (!first) o << sep; first = false; o << x; } return o.str(); }
template <class T> class Ring { std::vector<T> d_; std::size_t h_ = 0, n_ = 0; public: explicit Ring(std::size_t c) : d_(c) {} void push(T v) { d_[(h_ + n_) % d_.size()] = std::move(v); if (n_ < d_.size()) ++n_; else h_ = (h_ + 1) % d_.size(); }
  class iterator { const Ring* r_ = nullptr; std::size_t i_ = 0; public: using value_type = T; using difference_type = std::ptrdiff_t; using iterator_category = std::forward_iterator_tag; iterator() = default; iterator(const Ring* r, std::size_t i) : r_(r), i_(i) {} const T& operator*() const { return r_->d_[(r_->h_ + i_) % r_->d_.size()]; } iterator& operator++() { ++i_; return *this; } iterator operator++(int) { auto t = *this; ++i_; return t; } bool operator==(const iterator&) const = default; };
  iterator begin() const { return {this, 0}; } iterator end() const { return {this, n_}; } };
int main() {
  std::vector<Sale> s{{"N", "pen", 10, 1.5}, {"S", "ink", 2, 8.25}, {"N", "pad", 5, 3.2}, {"W", "pen", 7, 1.45}, {"S", "pen", 1, 1.6}, {"N", "ink", 1, 8.0}};
  std::map<std::string, double> by; for (const auto& x : s) by[x.shop] += x.total(); for (auto& [k, v] : by) std::cout << k << '=' << std::fixed << std::setprecision(2) << v << ' '; std::cout << '\n';
  std::cout << join(s | rv::filter([](auto& x) { return x.item == "pen"; }) | rv::transform([](auto& x) { return x.shop + std::to_string(x.qty); }), "+") << '\n';
  rg::sort(s, rg::greater{}, &Sale::total); std::cout << join(s | rv::transform(&Sale::item) | rv::take(3), ",") << ' ' << rg::max(s, {}, &Sale::qty).shop << ' ' << rg::count(s, "N", &Sale::shop) << '\n';
  auto [lo, hi] = rg::minmax(s | rv::transform(&Sale::price)); std::cout << lo << ' ' << hi << '\n';
  auto part = rg::stable_partition(s, [](auto& x) { return x.qty > 4; }); std::cout << rg::distance(s.begin(), part.begin()) << part.size() << s.front().item << '\n';
  std::cout << join(rv::iota(1) | rv::filter([](int n) { return n % 3 == 0 || n % 5 == 0; }) | rv::take_while([](int n) { return n < 30; }), " ") << '\n' ;
}
struct Extra { Extra() { std::string t = "the quick  brown fox"; std::set<std::size_t> n; for (auto w : t | rv::split(' ')) { std::string_view v(w.begin(), w.end()); n.insert(v.size()); std::cout << '<' << v << '>'; } std::cout << n.size() << '\n'; Ring<int> r(4); for (int i : rv::iota(1, 8)) r.push(i * i); std::cout << join(r, " ") << ' ' << std::accumulate(r.begin(), r.end(), 0) << ' ' << *rg::find_if(r, [](int x) { return x > 20; }) << '\n'; std::vector<std::vector<int>> g{{1, 2}, {}, {3}}; std::cout << join(g | rv::join, "") << join(rv::iota(0, 5) | rv::reverse | rv::drop(1), "") << '\n'; } } extra;
