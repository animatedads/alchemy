// ranges and views, projections, user iterators in algorithms
#include <algorithm>
#include <array>
#include <cctype>
#include <iomanip>
#include <iostream>
#include <iterator>
#include <map>
#include <numeric>
#include <ranges>
#include <set>
#include <sstream>
#include <string>
#include <string_view>
#include <vector>
namespace rv = std::views; namespace rg = std::ranges;
struct Emp { std::string name, dept; int pay; double rate; }; std::ostream& operator<<(std::ostream& o, const Emp& e) { return o << e.name << '/' << e.dept << '/' << e.pay; }
template <class R> void line(std::string_view tag, R&& r) { std::cout << tag << ':'; for (auto&& x : r) std::cout << ' ' << x; std::cout << '\n'; }
struct Collatz { struct It { using value_type = long; using difference_type = std::ptrdiff_t; long n = 1; bool end = true; long operator*() const { return n; } It& operator++() { if (n == 1) end = true; else n = n % 2 ? 3 * n + 1 : n / 2; return *this; } It operator++(int) { auto t = *this; ++*this; return t; } bool operator==(const It& o) const { return end == o.end && (end || n == o.n); } }; long from; It begin() const { return {from, false}; } It end() const { return {}; } };
int main() {
  std::vector<Emp> es{{"ann", "it", 50, 1.5}, {"bob", "hr", 30, 1}, {"cyd", "it", 70, 2}, {"dan", "ops", 30, 1.25}, {"eve", "hr", 45, 1}};
  rg::sort(es, rg::greater{}, &Emp::pay); line("pay", es); rg::stable_sort(es, {}, &Emp::dept); line("dept", es); line("names", es | rv::filter([](const Emp& e) { return e.pay > 40; }) | rv::transform(&Emp::name)); std::cout << rg::max_element(es, {}, &Emp::rate)->name << rg::count(es, "hr", &Emp::dept) << (rg::find(es, 30, &Emp::pay) - es.begin()) << rg::all_of(es, [](int p) { return p > 20; }, &Emp::pay) << '\n';
  std::map<std::string, std::vector<const Emp*>> by; for (auto& e : es) by[e.dept].push_back(&e); for (auto& [d, v] : by) { std::cout << std::left << std::setw(4) << d << std::right << std::setw(4) << std::accumulate(v.begin(), v.end(), 0, [](int s, auto* e) { return s + e->pay; }) << " "; rg::copy(v | rv::transform([](auto* e) { return e->name; }), std::ostream_iterator<std::string>(std::cout, ",")); std::cout << '\n'; }
  line("iota", rv::iota(1) | rv::transform([](int i) { return i * i; }) | rv::filter([](int i) { return i % 3 == 1; }) | rv::take(5)); line("drop", rv::iota(0, 10) | rv::drop_while([](int i) { return i < 4; }) | rv::reverse); line("keys", by | rv::keys);
  std::string text = "the cat and the hat and the bat"; std::map<std::string, int> freq; for (auto w : text | rv::split(' ')) ++freq[std::string(w.begin(), w.end())]; std::vector<std::pair<std::string, int>> f(freq.begin(), freq.end()); rg::sort(f, [](auto& a, auto& b) { return std::tie(b.second, a.first) < std::tie(a.second, b.first); }); for (auto& [w, n] : f | rv::take(3)) std::cout << w << n << ' '; std::cout << '\n';
  Collatz c{6}; line("collatz", c); std::cout << std::distance(c.begin(), c.end()) << ' ' << *std::max_element(c.begin(), c.end()) << ' ' << std::accumulate(c.begin(), c.end(), 0L) << ' ' << std::vector<long>(c.begin(), c.end()).size() << '\n';
  std::array<int, 8> a{5, 2, 8, 1, 9, 3, 7, 4}; rg::nth_element(a, a.begin() + 3); std::cout << a[3]; rg::sort(a); std::cout << *rg::lower_bound(a, 6) << (rg::upper_bound(a, 9) == a.end()) << rg::binary_search(a, 7); auto [lo, hi] = rg::minmax(a); std::cout << lo << hi; auto sub = rg::search(a, std::array{3, 4}); std::cout << sub.size() << sub.front(); auto p = rg::partition_point(a, [](int x) { return x < 5; }); std::cout << *p << '\n';
  std::vector<int> v(10); std::iota(v.begin(), v.end(), 0); auto odd = rg::stable_partition(v, [](int x) { return x % 2 == 0; }); std::cout << odd.size(); line("", v); rg::rotate(v, v.begin() + 5); line("rot", v); v.erase(rg::unique(v, {}, [](int x) { return x / 4; }).begin(), v.end()); line("uniq", v); std::set<int> s1{1, 2, 3, 4}, s2{3, 4, 5}; std::vector<int> out; rg::set_symmetric_difference(s1, s2, std::back_inserter(out)); line("sym", out); std::vector<int> ps; std::partial_sum(out.begin(), out.end(), std::back_inserter(ps), std::multiplies<>()); line("prod", ps); std::adjacent_difference(ps.begin(), ps.end(), ps.begin()); line("diff", ps);
  std::istringstream is("3 1 2 x 9"); std::vector<int> in{std::istream_iterator<int>(is), {}}; line("in", in); do { for (int x : in) std::cout << x; std::cout << ' '; } while (std::next_permutation(in.begin(), in.end())); std::cout << '\n'; std::cout << std::inner_product(a.begin(), a.end(), a.rbegin(), 0) << ' ' << std::reduce(a.begin(), a.end()) << ' ' << std::transform_reduce(a.begin(), a.end(), 0, std::plus<>(), [](int x) { return x & 1; }) << '\n'; }
