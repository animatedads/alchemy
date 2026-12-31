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
using Iv = std::pair<int, int>;
std::vector<Iv> merge(std::vector<Iv> v) { std::ranges::sort(v); std::vector<Iv> r; for (auto [a, b] : v) if (!r.empty() && a <= r.back().second) r.back().second = std::max(r.back().second, b); else r.emplace_back(a, b); return r; }
std::vector<Iv> gaps(const std::vector<Iv>& v, Iv all) { std::vector<Iv> g; int at = all.first; for (const auto& [a, b] : v) { if (a > at) g.push_back({at, a}); at = std::max(at, b); } if (at < all.second) g.push_back({at, all.second}); return g; }
std::ostream& operator<<(std::ostream& o, const std::vector<Iv>& v) { o << '{'; for (auto it = v.begin(); it != v.end(); ++it) o << (it == v.begin() ? "" : " ") << it->first << '-' << it->second; return o << '}'; }
int main() { std::vector<Iv> v{{8, 10}, {1, 3}, {2, 6}, {15, 18}, {17, 20}, {6, 7}}; auto m = merge(v); std::cout << m << ' ' << gaps(m, {0, 25}) << ' ' << merge({}) << ' '; int len = std::transform_reduce(m.begin(), m.end(), 0, std::plus<>(), [](const Iv& i) { return i.second - i.first; }); std::cout << len << ' ' << std::ranges::count_if(v, [](const Iv& i) { return i.first % 2 == 0; }) << '\n'; }
