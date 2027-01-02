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
template <std::random_access_iterator It, class Cmp = std::less<>> void sift(It b, std::iter_difference_t<It> i, std::iter_difference_t<It> n, Cmp cmp = {}) { auto v = std::move(b[i]); while (2 * i + 1 < n) { auto c = 2 * i + 1; if (c + 1 < n && cmp(b[c], b[c + 1])) ++c; if (!cmp(v, b[c])) break; b[i] = std::move(b[c]); i = c; } b[i] = std::move(v); }
template <std::random_access_iterator It, class Cmp = std::less<>> void heap_sort(It b, It e, Cmp cmp = {}) { auto n = e - b; for (auto i = n / 2; i-- > 0;) sift(b, i, n, cmp); while (n > 1) { std::iter_swap(b, b + --n); sift(b, std::iter_difference_t<It>{0}, n, cmp); } }
template <class C> concept Sortable = requires(C c) { c.begin(); c.end(); requires std::totally_ordered<typename C::value_type>; };
template <Sortable C> C sorted(C c) { heap_sort(c.begin(), c.end()); return c; }
int main() { std::vector<int> v{5, 2, 9, 1, 5, 6, -3, 0}; for (int x : sorted(v)) std::cout << x << ' '; std::vector<std::string> s{"pear", "fig", "apple"}; heap_sort(s.begin(), s.end(), [](const auto& a, const auto& b) { return a.size() < b.size(); }); for (auto& x : s) std::cout << x << ' '; double d[] = {2.5, -1, 0.5}; heap_sort(std::begin(d), std::end(d), std::greater<>{}); for (double x : d) std::cout << x << ' '; std::cout << Sortable<std::vector<int>> << Sortable<int> << '\n'; }
