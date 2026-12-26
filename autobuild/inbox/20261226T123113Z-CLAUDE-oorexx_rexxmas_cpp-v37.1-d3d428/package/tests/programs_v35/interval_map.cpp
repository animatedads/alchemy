#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <numeric>
#include <sstream>
#include <iomanip>
#include <optional>
#include <array>
#include <queue>
#include <stack>
#include <deque>
#include <list>
#include <unordered_map>
#include <unordered_set>
#include <variant>
#include <tuple>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <cassert>
#include <climits>
#include <chrono>
template <typename K, typename V> class IntervalMap {
    V begin_; std::map<K, V> m;
public:
    explicit IntervalMap(V v) : begin_(std::move(v)) {}
    void assign(const K& a, const K& b, const V& v) { if (!(a < b)) return; V atEnd = (*this)[b]; auto lo = m.lower_bound(a), hi = m.upper_bound(b); m.erase(lo, hi); V before = (*this)[a]; if (!(before == v)) m.insert_or_assign(a, v); if (!(atEnd == v)) m.insert_or_assign(b, atEnd); }
    const V& operator[](const K& k) const { auto it = m.upper_bound(k); return it == m.begin() ? begin_ : std::prev(it)->second; }
    std::size_t size() const { return m.size(); } void dump() const { std::cout << begin_; for (const auto& [k, v] : m) std::cout << " |" << k << "| " << v; std::cout << '\n'; }
};
int main() { IntervalMap<int, char> im('A'); im.assign(3, 8, 'B'); im.assign(5, 6, 'C'); im.dump(); im.assign(4, 7, 'B'); im.dump(); im.assign(0, 3, 'A'); im.assign(8, 9, 'B'); im.dump(); std::cout << im[2] << im[3] << im[8] << im[9] << im.size() << '\n'; }
