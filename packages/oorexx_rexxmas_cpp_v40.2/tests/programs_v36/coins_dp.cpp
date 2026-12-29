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
using Memo = std::map<std::pair<int, std::size_t>, long long>;
long long ways(int amt, const std::vector<int>& c, std::size_t k, Memo& memo) { if (amt == 0) return 1; if (amt < 0 || k == c.size()) return 0; auto [it, fresh] = memo.try_emplace({amt, k}, 0); if (!fresh) return it->second; long long w = ways(amt - c[k], c, k, memo) + ways(amt, c, k + 1, memo); return memo[{amt, k}] = w; }
std::vector<int> fewest(int amt, const std::vector<int>& c) { constexpr int inf = std::numeric_limits<int>::max() / 2; std::vector<int> best(amt + 1, inf), from(amt + 1, -1); best[0] = 0; for (int a = 1; a <= amt; ++a) for (int x : c) if (x <= a && best[a - x] + 1 < best[a]) { best[a] = best[a - x] + 1; from[a] = x; } std::vector<int> r; for (int a = amt; a > 0 && from[a] > 0; a -= from[a]) r.push_back(from[a]); return r; }
int main() { std::vector<int> uk{50, 20, 10, 5, 2, 1}; Memo m; std::cout << ways(50, uk, 0, m) << ' ' << m.size() << ' '; for (int x : fewest(88, uk)) std::cout << x << ' '; for (int x : fewest(6, {4, 3, 1})) std::cout << x; std::cout << ' ' << fewest(3, {2}).size() << '\n'; }
