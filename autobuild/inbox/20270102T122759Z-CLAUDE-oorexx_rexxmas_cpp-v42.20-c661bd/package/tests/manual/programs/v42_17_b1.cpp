// LRU cache with intrusive list, hash map, statistics
#include <functional>
#include <iostream>
#include <list>
#include <optional>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>
template <class K, class V, class Hash = std::hash<K>> class Lru {
  using Item = std::pair<const K, V>; std::list<Item> l_; std::unordered_map<K, typename std::list<Item>::iterator, Hash> m_; std::size_t cap_; std::function<void(const K&, V&&)> out_;
public:
  struct Stats { unsigned hit = 0, miss = 0, evict = 0; double rate() const { return hit + miss ? double(hit) / (hit + miss) : 0; } } stats;
  explicit Lru(std::size_t c, decltype(out_) out = {}) : cap_(c), out_(std::move(out)) {}
  V* get(const K& k) { auto it = m_.find(k); if (it == m_.end()) { ++stats.miss; return nullptr; } ++stats.hit; l_.splice(l_.begin(), l_, it->second); return &it->second->second; }
  template <class F> V& getOr(const K& k, F&& make) { if (V* v = get(k)) return *v; return put(k, std::forward<F>(make)(k)); }
  V& put(K k, V v) { if (auto it = m_.find(k); it != m_.end()) { it->second->second = std::move(v); l_.splice(l_.begin(), l_, it->second); return l_.front().second; } if (l_.size() == cap_) { auto& b = l_.back(); m_.erase(b.first); if (out_) out_(b.first, std::move(b.second)); l_.pop_back(); ++stats.evict; } l_.emplace_front(std::move(k), std::move(v)); m_[l_.front().first] = l_.begin(); return l_.front().second; }
  bool erase(const K& k) { auto n = m_.extract(k); if (n.empty()) return false; l_.erase(n.mapped()); return true; }
  auto begin() const { return l_.cbegin(); } auto end() const { return l_.cend(); } std::size_t size() const noexcept { return l_.size(); }
};
struct Point { int x, y; friend bool operator==(Point, Point) = default; }; struct PointHash { std::size_t operator()(Point p) const noexcept { return std::hash<long>{}(p.x * 31L + p.y); } };
int main() {
  std::vector<std::string> gone; Lru<std::string, int> c(3, [&](const std::string& k, int&& v) { gone.push_back(k + "=" + std::to_string(v)); });
  for (auto w : {"a", "b", "c", "a", "d", "b", "a", "e"}) c.getOr(w, [n = 0](const std::string& s) mutable { return int(s[0]) + n++; }) += 1;
  for (const auto& [k, v] : c) std::cout << k << ':' << v << ' '; std::cout << '\n'; for (auto& g : gone) std::cout << g << ' ';
  std::cout << c.stats.hit << '/' << c.stats.miss << '/' << c.stats.evict << ' ' << c.stats.rate() << '\n'; std::cout << c.erase("a") << c.erase("zz") << c.size() << '\n';
  Lru<Point, std::string, PointHash> p(2); p.put({1, 2}, "one"); p.put({3, 4}, "two"); p.put({1, 2}, "uno"); p.put({5, 6}, "three"); std::cout << (p.get({3, 4}) ? "yes" : "no") << *p.get({1, 2}) << p.begin()->second << '\n';
}
