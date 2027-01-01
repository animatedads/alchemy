#include <iostream>
#include <list>
#include <unordered_map>
#include <string>
#include <optional>
template <typename K, typename V>
class LruCache {
public:
    explicit LruCache(std::size_t cap) : cap_(cap) {}
    std::optional<V> get(const K& key) {
        auto it = index_.find(key);
        if (it == index_.end()) { ++misses_; return std::nullopt; }
        items_.splice(items_.begin(), items_, it->second);
        ++hits_;
        return it->second->second;
    }
    void put(const K& key, V value) {
        if (auto it = index_.find(key); it != index_.end()) {
            it->second->second = std::move(value);
            items_.splice(items_.begin(), items_, it->second);
            return;
        }
        if (items_.size() == cap_) { index_.erase(items_.back().first); items_.pop_back(); }
        items_.emplace_front(key, std::move(value));
        index_[key] = items_.begin();
    }
    void dump(std::ostream& os) const { for (const auto& [k, v] : items_) os << k << '=' << v << ' '; os << '(' << hits_ << '/' << misses_ << ")\n"; }
private:
    std::size_t cap_; std::list<std::pair<K, V>> items_; std::unordered_map<K, typename std::list<std::pair<K, V>>::iterator> index_; int hits_ = 0, misses_ = 0;
};
int main() {
    LruCache<std::string, int> c(3);
    c.put("a", 1); c.put("b", 2); c.put("c", 3); c.get("a"); c.put("d", 4); c.dump(std::cout);
    std::cout << c.get("b").has_value() << c.get("c").value_or(0) << '\n'; c.put("a", 10); c.dump(std::cout);
}
