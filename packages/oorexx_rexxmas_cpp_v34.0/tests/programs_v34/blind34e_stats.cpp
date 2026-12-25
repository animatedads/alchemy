#include <iostream>
#include <vector>
#include <algorithm>
#include <cmath>
#include <map>
#include <string>
#include <iomanip>
#include <numeric>
template <typename It> auto mean(It b, It e) { using T = typename std::iterator_traits<It>::value_type; return std::accumulate(b, e, T{}) / static_cast<double>(std::distance(b, e)); } template <typename T> T median(std::vector<T> v) { auto m = v.begin() + v.size() / 2; std::nth_element(v.begin(), m, v.end()); return *m; }
struct Hist { std::map<int, int> b; int w; explicit Hist(int width) : w(width) {} void add(double x) { ++b[static_cast<int>(std::floor(x / w)) * w]; } void print() const { for (auto [k, n] : b) std::cout << std::setw(3) << k << ' ' << std::string(n, '#') << '\n'; } };
int main() { std::vector<int> v{12, 7, 3, 25, 8, 19, 7}; std::cout << std::fixed << std::setprecision(3) << mean(v.begin(), v.end()) << ' ' << median(v) << ' '; auto [mn, mx] = std::minmax_element(v.begin(), v.end()); std::cout << *mn << *mx << '\n'; Hist h(10); for (int x : v) h.add(x); h.add(-3.5); h.print(); std::vector<int> d(v.size()); std::adjacent_difference(v.begin(), v.end(), d.begin()); for (int x : d) std::cout << x << ' '; std::partial_sum(v.begin(), v.end(), d.begin()); std::cout << d.back() << '\n'; std::map<std::string, std::vector<double>> g; g["a"] = {1, 2, 3}; g["b"].push_back(4.5); for (auto& [k, x] : g) std::cout << k << mean(x.begin(), x.end()) << ' '; std::cout << std::clamp(15, 0, 10) << std::max({3, 9, 4}) << ' ' << std::fmod(7.5, 2) << ' ' << std::trunc(-2.7) << '\n'; }
