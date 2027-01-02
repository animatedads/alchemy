#include <bits/stdc++.h>
using namespace std;
template<typename K, typename V, typename Hash = std::hash<K>>
class LRU {
  struct Node { K key; V val; };
  list<Node> items;
  unordered_map<K, typename list<Node>::iterator, Hash> index;
  size_t cap; size_t hits_ = 0, misses_ = 0;
public:
  explicit LRU(size_t c) : cap{c} {}
  void put(const K& k, V v) {
    if (auto it = index.find(k); it != index.end()) { it->second->val = std::move(v); items.splice(items.begin(), items, it->second); return; }
    if (items.size() == cap) { index.erase(items.back().key); items.pop_back(); }
    items.push_front({k, std::move(v)}); index[k] = items.begin();
  }
  std::optional<std::reference_wrapper<V>> get(const K& k) {
    auto it = index.find(k);
    if (it == index.end()) { ++misses_; return {}; }
    ++hits_; items.splice(items.begin(), items, it->second); return it->second->val;
  }
  pair<size_t,size_t> stats() const { return {hits_, misses_}; }
  template<class F> void each(F&& f) const { for (const auto& [k, v] : items) f(k, v); }
};
struct Point { int x, y; bool operator==(const Point&) const = default; };
struct PointHash { size_t operator()(const Point& p) const noexcept { return std::hash<int>{}(p.x) * 31 ^ std::hash<int>{}(p.y); } };
int main() {
  LRU<int, string> c(2);
  c.put(1, "one"); c.put(2, "two");
  if (auto v = c.get(1)) v->get() += "!";
  c.put(3, "three");
  for (int k : {1, 2, 3}) { auto v = c.get(k); cout << k << ':' << (v ? v->get() : "-"s) << ' '; }
  auto [h, m] = c.stats(); cout << "\nhits=" << h << " misses=" << m << '\n';
  c.each([](auto k, const auto& v) { cout << '(' << k << ',' << v << ')'; });
  cout << '\n';
  LRU<Point, int, PointHash> p{3};
  for (int i = 0; i < 6; ++i) p.put(Point{i % 4, i % 2}, i);
  p.each([](const Point& q, int v) { cout << q.x << q.y << '=' << v << ' '; });
  cout << '\n' << std::format("{:>8.3f}|{:<5}|{:^7}|", 22.0/7, 'x', "hi") << '\n';
}
