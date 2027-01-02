// graph algorithms, custom allocator-aware containers, disjoint sets, operators, generic lambdas
#include <algorithm>
#include <array>
#include <bitset>
#include <cstdint>
#include <functional>
#include <iostream>
#include <iterator>
#include <limits>
#include <map>
#include <numeric>
#include <optional>
#include <queue>
#include <set>
#include <stack>
#include <string>
#include <tuple>
#include <unordered_set>
#include <vector>
struct Edge { int to; long w; }; using Graph = std::vector<std::vector<Edge>>; constexpr long Inf = std::numeric_limits<long>::max();
std::pair<std::vector<long>, std::vector<int>> dijkstra(const Graph& g, int s) { std::vector<long> d(g.size(), Inf); std::vector<int> p(g.size(), -1); using Q = std::pair<long, int>; std::priority_queue<Q, std::vector<Q>, std::greater<>> q; q.emplace(d[s] = 0, s); while (!q.empty()) { auto [x, u] = q.top(); q.pop(); if (x > d[u]) continue; for (auto [v, w] : g[u]) if (auto n = x + w; n < d[v]) { d[v] = n; p[v] = u; q.push({n, v}); } } return {std::move(d), std::move(p)}; }
class Dsu { std::vector<int> p_, r_; public: explicit Dsu(int n) : p_(n), r_(n, 1) { std::iota(p_.begin(), p_.end(), 0); } int find(int x) { return p_[x] == x ? x : p_[x] = find(p_[x]); } bool join(int a, int b) { a = find(a), b = find(b); if (a == b) return false; if (r_[a] < r_[b]) std::swap(a, b); p_[b] = a; r_[a] += r_[b]; return true; } int size(int x) { return r_[find(x)]; } };
struct Tarjan { const Graph& g; std::vector<int> low, num; std::vector<bool> on; std::stack<int> st; int t = 0; std::vector<std::vector<int>> out; explicit Tarjan(const Graph& g) : g(g), low(g.size()), num(g.size()), on(g.size()) { for (std::size_t i = 0; i < g.size(); ++i) if (!num[i]) go(int(i)); } void go(int u) { low[u] = num[u] = ++t; st.push(u); on[u] = true; for (auto& e : g[u]) { if (!num[e.to]) { go(e.to); low[u] = std::min(low[u], low[e.to]); } else if (on[e.to]) low[u] = std::min(low[u], num[e.to]); } if (low[u] == num[u]) { auto& c = out.emplace_back(); int v; do { v = st.top(); st.pop(); on[v] = false; c.push_back(v); } while (v != u); std::sort(c.begin(), c.end()); } } };
template <std::size_t R, std::size_t C> struct Grid { std::array<std::string_view, R> rows; std::optional<int> bfs(char a, char b) const { std::queue<std::tuple<int, int, int>> q; std::bitset<R * C> seen; for (int r = 0; r < int(R); ++r) if (auto c = rows[r].find(a); c != std::string_view::npos) q.emplace(r, c, 0), seen.set(r * C + c); while (!q.empty()) { const auto [r, c, d] = q.front(); q.pop(); if (rows[r][c] == b) return d; static constexpr int dr[] = {0, 1, 0, -1}; for (int k = 0; k < 4; ++k) { int y = r + dr[k], x = c + dr[(k + 1) & 3]; if (y < 0 || x < 0 || y >= int(R) || x >= int(C) || rows[y][x] == '#' || seen[y * C + x]) continue; seen[y * C + x] = 1; q.emplace(y, x, d + 1); } } return {}; } };
int main() {
  Graph g(7); auto add = [&g](int a, int b, long w) { g[a].push_back({b, w}); }; for (auto [a, b, w] : std::initializer_list<std::tuple<int, int, int>>{{0, 1, 7}, {0, 2, 3}, {2, 1, 2}, {1, 3, 4}, {3, 0, 1}, {3, 4, 9}, {4, 5, 1}, {5, 4, 1}}) add(a, b, w);
  auto [d, p] = dijkstra(g, 0); for (auto x : d) std::cout << (x == Inf ? -1 : x) << ' '; std::string path; for (int v = 5; v != -1; v = p[v]) path.insert(0, 1, char('0' + v)); std::cout << path << '\n'; for (const Tarjan t(g); auto& c : t.out) { std::cout << '{'; for (int v : c) std::cout << v; std::cout << '}'; } std::cout << '\n';
  std::vector<std::tuple<long, int, int>> es; for (int u = 0; u < 7; ++u) for (auto& e : g[u]) es.emplace_back(e.w, u, e.to); std::sort(es.begin(), es.end()); Dsu s(7); long tot = 0; for (auto& [w, a, b] : es) tot += s.join(a, b) ? w : 0; std::cout << tot << s.size(5) << s.size(6) << '\n';
  Grid<4, 6> m{{"S.#...", ".##.#.", "......", "#.##.E"}}; std::cout << m.bfs('S', 'E').value_or(-1) << m.bfs('S', 'X').value_or(-1) << '\n'; std::function<int(int, int)> ack = [&](int a, int b) { return !a ? b + 1 : !b ? ack(a - 1, 1) : ack(a - 1, ack(a, b - 1)); }; std::cout << ack(2, 2) << '\n'; std::unordered_set<std::string> u{"x", "y"}; std::cout << u.count("x") << std::size(u) << '\n';
}
