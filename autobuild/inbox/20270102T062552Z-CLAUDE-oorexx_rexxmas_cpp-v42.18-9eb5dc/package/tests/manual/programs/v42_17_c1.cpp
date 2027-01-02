// graph algorithms with pointers as keys
#include <algorithm>
#include <deque>
#include <functional>
#include <iostream>
#include <limits>
#include <map>
#include <memory>
#include <numeric>
#include <optional>
#include <queue>
#include <set>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>
struct Node { std::string name; std::vector<std::pair<Node*, double>> out; };
class Graph {
  std::vector<std::unique_ptr<Node>> nodes_; std::unordered_map<std::string, Node*> by_;
public:
  Node& operator[](const std::string& n) { auto [it, fresh] = by_.try_emplace(n, nullptr); if (fresh) { nodes_.push_back(std::make_unique<Node>(Node{n, {}})); it->second = nodes_.back().get(); } return *it->second; }
  Graph& edge(const std::string& a, const std::string& b, double w) { Node& x = (*this)[a]; x.out.emplace_back(&(*this)[b], w); return *this; }
  auto begin() const { return nodes_.begin(); } auto end() const { return nodes_.end(); } std::size_t size() const { return nodes_.size(); }
};
struct Path { double cost; std::vector<std::string> via; };
std::optional<Path> shortest(Graph& g, const std::string& from, const std::string& to) {
  std::unordered_map<const Node*, double> dist; std::unordered_map<const Node*, const Node*> prev;
  using Item = std::pair<double, std::string>; std::priority_queue<Item, std::vector<Item>, std::greater<>> q; dist[&g[from]] = 0; q.emplace(0, from);
  while (!q.empty()) { auto [d, n] = q.top(); q.pop(); const Node* u = &g[n]; if (d > dist.at(u)) continue; if (n == to) { Path p{d, {}}; for (const Node* x = u; x; x = prev.count(x) ? prev[x] : nullptr) p.via.push_back(x->name); std::reverse(p.via.begin(), p.via.end()); return p; }
    for (const auto& [v, w] : u->out) { auto it = dist.find(v); if (it == dist.end() || d + w < it->second) { dist[v] = d + w; prev[v] = u; q.emplace(d + w, v->name); } } }
  return std::nullopt;
}
std::vector<std::string> topo(const Graph& g) { std::unordered_map<Node*, int> in; for (auto& n : g) for (auto& [v, w] : n->out) ++in[v]; std::deque<Node*> q; for (auto& n : g) if (!in.contains(n.get())) q.push_back(n.get()); std::vector<std::string> r; while (!q.empty()) { Node* n = q.front(); q.pop_front(); r.push_back(n->name); for (auto& [v, w] : n->out) if (--in[v] == 0) q.push_back(v); } return r; }
bool cyclic(const Graph& g) { std::unordered_set<const Node*> done, on; std::function<bool(const Node*)> go = [&](const Node* n) { if (on.count(n)) return true; if (!done.insert(n).second) return false; on.insert(n); for (auto& e : n->out) if (go(e.first)) return true; on.erase(n); return false; }; return std::any_of(g.begin(), g.end(), [&](auto& n) { return go(n.get()); }); }
struct Dsu { std::vector<int> p; explicit Dsu(int n) : p(n) { std::iota(p.begin(), p.end(), 0); } int find(int x) { return p[x] == x ? x : p[x] = find(p[x]); } bool join(int a, int b) { a = find(a), b = find(b); return a == b ? false : (p[a] = b, true); } };
int main() {
  Graph g; g.edge("a", "b", 4).edge("a", "c", 1.5).edge("c", "b", 2).edge("b", "d", 1).edge("c", "d", 5); g["lonely"];
  if (auto p = shortest(g, "a", "d")) { std::cout << p->cost << ':'; for (auto& s : p->via) std::cout << ' ' << s; std::cout << '\n'; } std::cout << shortest(g, "d", "a").has_value() << g.size() << '\n';
  for (auto& s : topo(g)) std::cout << s << ' '; std::cout << cyclic(g); g.edge("d", "a", 1); std::cout << cyclic(g) << topo(g).size() << '\n';
  std::vector<std::tuple<int, int, int>> es{{7, 0, 1}, {3, 1, 2}, {5, 0, 2}, {9, 2, 3}, {1, 3, 4}}; std::sort(es.begin(), es.end()); Dsu d(5); int total = 0; for (auto [w, a, b] : es) if (d.join(a, b)) total += w; std::cout << total << '\n';
  const double inf = std::numeric_limits<double>::infinity(); std::vector<std::vector<double>> m(3, std::vector<double>(3, inf)); m[0][1] = 2; m[1][2] = 3; m[0][2] = 9; for (int k = 0; k < 3; ++k) for (int i = 0; i < 3; ++i) for (int j = 0; j < 3; ++j) m[i][j] = std::min(m[i][j], m[i][k] + m[k][j]); for (auto& r : m) { for (double x : r) std::cout << x << ' '; std::cout << '/'; } std::cout << '\n';
}
