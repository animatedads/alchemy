#include <iostream>
#include <vector>
#include <numeric>
#include <algorithm>
#include <iterator>
#include <set>
int main() {
  std::vector<int> v(10); std::iota(v.begin(), v.end(), 1);
  std::vector<int> sq; std::transform(v.begin(), v.end(), std::back_inserter(sq), [](int x) { return x * x; });
  std::copy_if(sq.begin(), sq.end(), std::ostream_iterator<int>(std::cout, " "), [](int x) { return x % 2; }); std::cout << '\n';
  auto mid = std::partition(v.begin(), v.end(), [](int x) { return x > 5; }); std::cout << (mid - v.begin()) << ' ';
  std::sort(v.begin(), v.end(), std::greater<>()); std::cout << v.front() << ' ' << *std::lower_bound(sq.begin(), sq.end(), 30) << '\n';
  std::rotate(v.begin(), v.begin() + 3, v.end()); for (int x : v) std::cout << x << ' '; std::cout << '\n';
  auto [lo, hi] = std::minmax_element(v.begin(), v.end()); std::cout << *lo << *hi << ' ' << std::accumulate(v.begin(), v.end(), 1LL, std::multiplies<>()) << '\n';
  std::set<int> a{1, 2, 3, 4}, b{3, 4, 5}; std::vector<int> both; std::set_intersection(a.begin(), a.end(), b.begin(), b.end(), std::back_inserter(both)); for (int x : both) std::cout << x; std::cout << '\n';
  std::vector<std::vector<int>> g(3, std::vector<int>(3)); for (int i = 0; i < 9; ++i) g[i / 3][i % 3] = i; for (auto& r : g) { std::reverse(r.begin(), r.end()); for (int x : r) std::cout << x; } std::cout << '\n';
  std::string s = "banana"; std::sort(s.begin(), s.end()); s.erase(std::unique(s.begin(), s.end()), s.end()); std::cout << s << ' ' << std::is_sorted(s.begin(), s.end()) << '\n';
  do { std::cout << s << ' '; } while (std::next_permutation(s.begin(), s.end())); std::cout << '\n';
}
