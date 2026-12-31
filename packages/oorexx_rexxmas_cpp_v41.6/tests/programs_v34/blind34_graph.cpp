#include <iostream>
#include <vector>
#include <queue>
#include <limits>
#include <functional>
#include <utility>
using Edge = std::pair<int, int>;
class Graph {
  std::vector<std::vector<Edge>> adj;
public:
  explicit Graph(int n) : adj(n) {}
  void add(int a, int b, int w) { adj[a].push_back({b, w}); adj[b].emplace_back(a, w); }
  std::vector<int> dijkstra(int s) const {
    constexpr int INF = std::numeric_limits<int>::max();
    std::vector<int> d(adj.size(), INF);
    std::priority_queue<Edge, std::vector<Edge>, std::greater<Edge>> pq;
    d[s] = 0; pq.push({0, s});
    while (!pq.empty()) {
      auto [du, u] = pq.top(); pq.pop();
      if (du > d[u]) continue;
      for (const auto& [v, w] : adj[u]) if (d[u] + w < d[v]) { d[v] = d[u] + w; pq.push({d[v], v}); }
    }
    return d;
  }
  void dfs(int u, std::vector<bool>& seen, const std::function<void(int)>& visit) const {
    if (seen[u]) return; seen[u] = true; visit(u);
    for (auto& e : adj[u]) dfs(e.first, seen, visit);
  }
};
int main() {
  Graph g(6); g.add(0, 1, 7); g.add(0, 2, 9); g.add(0, 5, 14); g.add(1, 2, 10); g.add(1, 3, 15); g.add(2, 3, 11); g.add(2, 5, 2); g.add(3, 4, 6); g.add(4, 5, 9);
  for (int d : g.dijkstra(0)) std::cout << d << ' ';
  std::cout << '\n';
  std::vector<bool> seen(6); g.dfs(0, seen, [](int u) { std::cout << u << ','; });
  std::cout << '\n';
}
