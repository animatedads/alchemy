// LRU cache, bloom filter, trie, event simulation, templates with policies
#include <array>
#include <bitset>
#include <chrono>
#include <cstdint>
#include <functional>
#include <iostream>
#include <list>
#include <map>
#include <memory>
#include <optional>
#include <queue>
#include <string>
#include <string_view>
#include <tuple>
#include <unordered_map>
#include <utility>
#include <vector>
struct NoStats { void hit() {} void miss() {} friend std::ostream& operator<<(std::ostream& o, const NoStats&) { return o << "-"; } }; struct Counting { int h = 0, m = 0; void hit() { ++h; } void miss() { ++m; } friend std::ostream& operator<<(std::ostream& o, const Counting& c) { return o << c.h << '/' << c.h + c.m; } };
template <class K, class V, class Stats = NoStats, class Hash = std::hash<K>> class Lru : private Stats { using Item = std::pair<const K, V>; std::list<Item> items_; std::unordered_map<K, typename std::list<Item>::iterator, Hash> index_; std::size_t cap_; std::function<void(const K&, V&)> evict_;
public: explicit Lru(std::size_t n, std::function<void(const K&, V&)> e = {}) : cap_(n), evict_(std::move(e)) {} V* get(const K& k) { auto it = index_.find(k); if (it == index_.end()) { this->miss(); return nullptr; } this->hit(); items_.splice(items_.begin(), items_, it->second); return &it->second->second; }
  template <class... A> V& put(const K& k, A&&... a) { if (V* v = get(k)) return *v = V(std::forward<A>(a)...); if (items_.size() == cap_) { auto& last = items_.back(); if (evict_) evict_(last.first, last.second); index_.erase(last.first); items_.pop_back(); } items_.emplace_front(std::piecewise_construct, std::forward_as_tuple(k), std::forward_as_tuple(std::forward<A>(a)...)); index_[k] = items_.begin(); return items_.front().second; } const Stats& stats() const { return *this; } auto begin() const { return items_.cbegin(); } auto end() const { return items_.cend(); } };
class Trie { struct Node { std::array<std::unique_ptr<Node>, 26> kid; bool word = false; }; std::unique_ptr<Node> root_ = std::make_unique<Node>(); static void walk(const Node& n, std::string& s, std::vector<std::string>& out) { if (n.word) out.push_back(s); for (std::size_t i = 0; i < n.kid.size(); ++i) if (const auto& k = n.kid[i]) { s.push_back(static_cast<char>('a' + i)); walk(*k, s, out); s.pop_back(); } }
public: Trie(std::initializer_list<std::string_view> l) { for (auto w : l) add(w); } void add(std::string_view w) { Node* n = root_.get(); for (char c : w) { auto& k = n->kid[c - 'a']; if (!k) k = std::make_unique<Node>(); n = k.get(); } n->word = true; } std::vector<std::string> with(std::string p) const { const Node* n = root_.get(); for (char c : p) if (n = n->kid[c - 'a'].get(); !n) return {}; std::vector<std::string> r; walk(*n, p, r); return r; } };
template <std::size_t Bits, std::size_t Hashes> class Bloom { std::bitset<Bits> b_; static constexpr std::uint64_t fnv(std::string_view s, std::uint64_t h) { for (unsigned char c : s) h = (h ^ c) * 1099511628211ull; return h; } template <std::size_t... I> void set(std::string_view s, std::index_sequence<I...>) { (b_.set(fnv(s, 14695981039346656037ull + I) % Bits), ...); } template <std::size_t... I> bool has(std::string_view s, std::index_sequence<I...>) const { return (b_[fnv(s, 14695981039346656037ull + I) % Bits] && ...); } public: void add(std::string_view s) { set(s, std::make_index_sequence<Hashes>{}); } bool maybe(std::string_view s) const { return has(s, std::make_index_sequence<Hashes>{}); } std::size_t ones() const { return b_.count(); } };
class Sim { public: using Time = std::chrono::milliseconds; private: struct Ev { Time at; long seq; std::function<void(Sim&)> f; bool operator>(const Ev& o) const { return std::tie(at, seq) > std::tie(o.at, o.seq); } }; std::priority_queue<Ev, std::vector<Ev>, std::greater<Ev>> q_; Time now_{0}; long seq_ = 0; public: Time now() const { return now_; } template <class D> void in(D d, std::function<void(Sim&)> f) { q_.push(Ev{now_ + std::chrono::duration_cast<Time>(d), seq_++, std::move(f)}); } long run(Time until) { long n = 0; while (!q_.empty() && q_.top().at <= until) { Ev e = q_.top(); q_.pop(); now_ = e.at; e.f(*this); ++n; } return n; } };
struct Loud { std::string s; Loud(std::string a, int n) { while (n--) s += a; } Loud(const Loud&) = delete; Loud(Loud&& o) noexcept : s(std::move(o.s)) { o.s = "gone"; } Loud& operator=(Loud&&) = default; };
int main() {
  Lru<std::string, int, Counting> c(2, [](const std::string& k, int& v) { std::cout << "-" << k << v << ' '; }); c.put("a", 1); c.put("b", 2); ++*c.get("a"); c.put("c", 3); std::cout << (c.get("b") ? "b" : "no") << *c.get("a"); c.put("a", 9); for (auto& [k, v] : c) std::cout << ' ' << k << v; std::cout << ' ' << c.stats() << '\n'; Lru<int, Loud> l(3); l.put(1, "xy", 2); l.put(2, std::string("z"), 3); std::cout << l.get(1)->s << l.put(2, "q", 1).s << l.stats() << (l.get(7) == nullptr) << '\n';
  Trie t{"car", "card", "care", "cat", "dog", "do"}; for (const char* p : {"car", "do", "x", ""}) { std::cout << p << ':'; for (auto& w : t.with(p)) std::cout << w << ' '; } std::cout << '\n'; Bloom<256, 3> b; for (auto w : {"one", "two", "three"}) b.add(w); std::cout << b.maybe("one") << b.maybe("three") << b.maybe("four") << (b.ones() <= 9) << '\n';
  using namespace std::chrono_literals; Sim s; int ticks = 0; std::function<void(Sim&)> tick = [&](Sim& x) { std::cout << 't' << x.now().count() << ' '; if (++ticks < 4) x.in(250ms, tick); }; s.in(0s, tick); s.in(0.5s, [](Sim& x) { std::cout << "half "; x.in(1us, [](Sim&) { std::cout << "now "; }); }); s.in(1min, [](Sim&) { std::cout << "never"; }); long n = s.run(10s); std::cout << n << ' ' << s.now().count() << '\n'; }
