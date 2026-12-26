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
template <class T, std::size_t N> class Ring { std::array<std::optional<T>, N> d; std::size_t head = 0, count = 0; public: bool push(T v) { if (count == N) return false; d[(head + count++) % N].emplace(std::move(v)); return true; } std::optional<T> pop() { if (!count) return {}; auto r = std::move(d[head]); d[head].reset(); head = (head + 1) % N; --count; return r; } template <class F> void each(F&& f) const { for (std::size_t i = 0; i < count; ++i) std::invoke(f, *d[(head + i) % N]); } constexpr std::size_t capacity() const { return N; } std::size_t size() const { return count; } };
struct Job { int id; std::string what; std::string show() const { return what + std::to_string(id); } };
int main() { Ring<Job, 3> r; int next = 0; std::string trace; for (char c : std::string("ppppqpqqqqp")) { if (c == 'p') trace += r.push({next, "j"}) ? '+' : 'x', ++next; else if (auto j = r.pop()) trace += j->show(); else trace += '.'; } std::cout << trace << ' ' << r.size() << '/' << r.capacity() << ' '; r.push({77, "k"}); r.each([](const Job& j) { std::cout << j.show() << ';'; }); Ring<std::unique_ptr<int>, 2> u; u.push(std::make_unique<int>(5)); std::cout << **u.pop() << u.size() << (u.pop() ? 'y' : 'n') << '\n'; }
