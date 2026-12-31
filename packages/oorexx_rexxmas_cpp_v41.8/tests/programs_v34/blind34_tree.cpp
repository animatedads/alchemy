#include <iostream>
#include <memory>
#include <optional>
#include <functional>
#include <string>
template<class K, class V, class Cmp = std::less<K>> class Tree {
  struct Node { K k; V v; std::unique_ptr<Node> l, r; Node(K a, V b) : k(std::move(a)), v(std::move(b)) {} };
  std::unique_ptr<Node> root; Cmp cmp; std::size_t n = 0;
  static int height(const std::unique_ptr<Node>& t) { return t ? 1 + std::max(height(t->l), height(t->r)) : 0; }
  void walk(const Node* t, const std::function<void(const K&, const V&)>& f) const { if (!t) return; walk(t->l.get(), f); f(t->k, t->v); walk(t->r.get(), f); }
public:
  bool insert(K k, V v) { std::unique_ptr<Node>* p = &root; while (*p) { if (cmp(k, (*p)->k)) p = &(*p)->l; else if (cmp((*p)->k, k)) p = &(*p)->r; else { (*p)->v = std::move(v); return false; } } *p = std::make_unique<Node>(std::move(k), std::move(v)); ++n; return true; }
  std::optional<V> find(const K& k) const { const Node* t = root.get(); while (t) { if (cmp(k, t->k)) t = t->l.get(); else if (cmp(t->k, k)) t = t->r.get(); else return t->v; } return {}; }
  int height() const { return height(root); } std::size_t size() const { return n; } void each(std::function<void(const K&, const V&)> f) const { walk(root.get(), f); }
};
int main() {
  Tree<std::string, int> t; for (auto w : {"m", "c", "x", "a", "d", "z", "c"}) t.insert(w, static_cast<int>(t.size()));
  t.each([](const std::string& k, int v) { std::cout << k << v << ' '; }); std::cout << t.size() << t.height() << '\n';
  if (auto v = t.find("d")) std::cout << *v << '\n'; std::cout << t.find("q").has_value() << '\n';
  Tree<int, char, std::greater<int>> g; g.insert(1, 'a'); g.insert(5, 'b'); g.insert(3, 'c'); g.each([](int k, char c) { std::cout << k << c; }); std::cout << '\n';
}
