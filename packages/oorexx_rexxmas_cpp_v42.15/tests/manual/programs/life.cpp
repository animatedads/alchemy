#include <iostream>
#include <array>
#include <memory>
#include <vector>
#include <queue>
#include <string>
#include <numeric>
#include <algorithm>
#include <utility>
constexpr int W = 8, H = 8;
using Grid = std::array<std::array<bool, W>, H>;
constexpr int neighbours(const Grid& g, int r, int c) {
  int n = 0;
  for (int dr = -1; dr <= 1; ++dr)
    for (int dc = -1; dc <= 1; ++dc) {
      if (!dr && !dc) continue;
      n += g[(r + dr + H) % H][(c + dc + W) % W];
    }
  return n;
}
Grid step(const Grid& g) {
  Grid out{};
  for (int r = 0; r < H; r++) for (int c = 0; c < W; c++) { int n = neighbours(g, r, c); out[r][c] = g[r][c] ? (n == 2 || n == 3) : n == 3; }
  return out;
}
int population(const Grid& g) { return std::accumulate(g.begin(), g.end(), 0, [](int s, auto& row) { return s + std::count(row.begin(), row.end(), true); }); }
struct Tree { struct Node { int v; std::unique_ptr<Node> l, r; Node(int x) : v(x) {} }; std::unique_ptr<Node> root; int size = 0;
  bool insert(int v) { auto* slot = &root; while (*slot) { if (v == (*slot)->v) return false; slot = v < (*slot)->v ? &(*slot)->l : &(*slot)->r; } *slot = std::make_unique<Node>(v); ++size; return true; }
  static int height(const Node* n) { return n ? 1 + std::max(height(n->l.get()), height(n->r.get())) : 0; }
  void inorder(const Node* n, std::vector<int>& out) const { if (!n) return; inorder(n->l.get(), out); out.push_back(n->v); inorder(n->r.get(), out); }
  std::string levels() const { std::string s; std::queue<const Node*> q; q.push(root.get()); while (!q.empty()) { auto n = q.front(); q.pop(); s += std::to_string(n->v) + " "; if (n->l) q.push(n->l.get()); if (n->r) q.push(n->r.get()); } return s; }
};
int main() {
  Grid g{};
  for (auto [r, c] : {std::pair{0,1}, {1,2}, {2,0}, {2,1}, {2,2}}) g[r][c] = true;
  for (int i = 0; i < 8; ++i) g = step(g);
  for (const auto& row : g) { for (bool b : row) std::cout << (b ? '#' : '.'); std::cout << '\n'; }
  std::cout << "pop " << population(g) << '\n';
  Tree t; unsigned seed = 7;
  for (int i = 0; i < 30; ++i) { seed = seed * 1103515245u + 12345u; t.insert((seed >> 16) % 50); }
  std::vector<int> v; t.inorder(t.root.get(), v);
  std::cout << t.size << ' ' << Tree::height(t.root.get()) << ' ' << std::is_sorted(v.begin(), v.end()) << '\n' << t.levels() << '\n';
  std::priority_queue<std::pair<int,int>> pq; for (int x : v) pq.emplace(x % 7, -x);
  for (int i = 0; i < 5; ++i) { auto [a, b] = pq.top(); pq.pop(); std::cout << a << '/' << -b << ' '; }
  std::cout << std::endl;
}
