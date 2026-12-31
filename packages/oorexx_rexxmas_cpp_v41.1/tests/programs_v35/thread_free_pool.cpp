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
#include <bitset>
#include <cstddef>
#include <cstdio>
#include <compare>
class Arena { std::vector<std::unique_ptr<std::byte[]>> blocks; std::size_t used = 0, cap = 0; public: std::size_t total = 0; void* take(std::size_t n) { n = (n + 7) & ~std::size_t{7}; if (blocks.empty() || used + n > cap) { cap = std::max<std::size_t>(64, n); blocks.push_back(std::make_unique<std::byte[]>(cap)); used = 0; } total += n; void* p = blocks.back().get() + used; used += n; return p; } std::size_t count() const { return blocks.size(); } };
struct Handle { std::uint32_t index : 24; std::uint32_t gen : 8; friend bool operator==(Handle a, Handle b) { return a.index == b.index && a.gen == b.gen; } };
template <class T> class Slots { struct Slot { std::optional<T> v; std::uint8_t gen = 0; }; std::vector<Slot> s; std::vector<std::uint32_t> free_; public: template <class... A> Handle make(A&&... a) { std::uint32_t i; if (free_.empty()) { i = static_cast<std::uint32_t>(s.size()); s.emplace_back(); } else { i = free_.back(); free_.pop_back(); } s[i].v.emplace(std::forward<A>(a)...); return {i, s[i].gen}; } T* get(Handle h) { return h.index < s.size() && s[h.index].gen == h.gen && s[h.index].v ? &*s[h.index].v : nullptr; } bool drop(Handle h) { if (!get(h)) return false; s[h.index].v.reset(); ++s[h.index].gen; free_.push_back(h.index); return true; } };
int main() { Arena a; for (int i = 1; i <= 10; ++i) a.take(static_cast<std::size_t>(i * 3)); std::cout << a.count() << ' ' << a.total << ' '; Slots<std::string> s; auto h1 = s.make("one"); auto h2 = s.make(3, 'x'); std::cout << *s.get(h1) << *s.get(h2) << s.drop(h1) << s.drop(h1); auto h3 = s.make("new"); std::cout << h3.index << h3.gen << (s.get(h1) == nullptr) << *s.get(h3) << (h1 == h3) << ' ' << sizeof(Handle) << '\n'; }
