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
struct P { int r, c; bool operator==(const P&) const = default; };
template <> struct std::hash<P> { std::size_t operator()(const P& p) const noexcept { return std::hash<long long>{}((static_cast<long long>(p.r) << 32) ^ p.c); } };
int main() {
    const std::vector<std::string> m{"S.#.", "..#E", ".#..", "...."}; P s{}, e{}; for (int r = 0; r < 4; ++r) for (int c = 0; c < 4; ++c) { if (m[r][c] == 'S') s = {r, c}; else if (m[r][c] == 'E') e = {r, c}; }
    std::unordered_map<P, P> from; std::unordered_set<P> seen{s}; std::deque<P> q{s};
    constexpr std::array<std::pair<int, int>, 4> dirs{{{0, 1}, {1, 0}, {0, -1}, {-1, 0}}};
    while (!q.empty() && !(q.front() == e)) { P p = q.front(); q.pop_front(); for (auto [dr, dc] : dirs) { P n{p.r + dr, p.c + dc}; if (n.r < 0 || n.c < 0 || n.r >= 4 || n.c >= 4 || m[n.r][n.c] == '#' || !seen.insert(n).second) continue; from[n] = p; q.push_back(n); } }
    std::vector<P> path; for (P p = e; !(p == s); p = from.at(p)) path.push_back(p); std::cout << path.size() << ':'; for (auto it = path.rbegin(); it != path.rend(); ++it) std::cout << ' ' << it->r << it->c; std::cout << '\n';
}
