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
template <class T, std::size_t N> class Pool {
    std::array<std::optional<T>, N> slots; std::vector<std::size_t> freeList;
public:
    class Handle { Pool* p; std::size_t i; friend class Pool; Handle(Pool* q, std::size_t k) : p(q), i(k) {} public: Handle(Handle&& o) noexcept : p(std::exchange(o.p, nullptr)), i(o.i) {} Handle(const Handle&) = delete; ~Handle() { if (p) p->release(i); } T* operator->() { return &*p->slots[i]; } T& operator*() { return *p->slots[i]; } };
    Pool() { for (std::size_t i = N; i-- > 0;) freeList.push_back(i); }
    template <class... A> std::optional<Handle> take(A&&... a) { if (freeList.empty()) return std::nullopt; auto i = freeList.back(); freeList.pop_back(); slots[i].emplace(std::forward<A>(a)...); return Handle(this, i); }
    std::size_t available() const { return freeList.size(); }
private: void release(std::size_t i) { slots[i].reset(); freeList.push_back(i); }
};
struct Conn { std::string host; int port; Conn(std::string h, int p) : host(std::move(h)), port(p) { std::cout << "open " << host << '\n'; } ~Conn() { std::cout << "close " << host << '\n'; } };
int main() { Pool<Conn, 2> pool; auto a = pool.take("alpha", 1); { auto b = pool.take("beta", 2); auto c = pool.take("gamma", 3); std::cout << pool.available() << b.has_value() << c.has_value() << (*b)->port << '\n'; } std::cout << pool.available() << (*a)->host << '\n'; auto d = pool.take("delta", 4); std::cout << (**d).host << '\n'; }
