#include <iostream>
#include <vector>
#include <string>
#include <functional>
#include <optional>
#include <utility>
template <class K, class V> class HashMap { struct Entry { K key; V val; bool used = false, dead = false; }; std::vector<Entry> t; std::size_t n = 0; std::size_t slot(const K& k) const { std::size_t h = hash(k) % t.size(); while (t[h].used && !(t[h].key == k && !t[h].dead)) h = (h + 1) % t.size(); return h; } static std::size_t hash(int k) { return static_cast<std::size_t>(k) * 2654435761u; } static std::size_t hash(const std::string& s) { std::size_t h = 0; for (char c : s) h = h * 31 + c; return h; } void grow() { std::vector<Entry> old = std::move(t); t = std::vector<Entry>(old.size() * 2); n = 0; for (auto& e : old) if (e.used && !e.dead) put(std::move(e.key), std::move(e.val)); }
public: HashMap() : t(4) {} void put(K k, V v) { if ((n + 1) * 10 > t.size() * 7) grow(); auto& e = t[slot(k)]; if (!e.used) ++n; e.key = std::move(k); e.val = std::move(v); e.used = true; e.dead = false; } std::optional<V> get(const K& k) const { const auto& e = t[slot(k)]; if (e.used) return e.val; return {}; } bool erase(const K& k) { auto& e = t[slot(k)]; if (!e.used) return false; e.dead = true; return true; } std::size_t buckets() const { return t.size(); } };
int main() { HashMap<std::string, int> m; for (std::string w : {"one", "two", "three", "four", "five", "six"}) m.put(w, static_cast<int>(w.size())); std::cout << *m.get("three") << m.get("seven").has_value() << m.erase("one") << m.erase("one") << m.get("one").value_or(-1) << ' ' << m.buckets() << '\n'; HashMap<int, std::string> q; for (int i = 0; i < 20; ++i) q.put(i * 7, std::to_string(i)); std::cout << *q.get(49) << *q.get(133) << q.buckets() << '\n'; }
