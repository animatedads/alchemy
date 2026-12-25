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
template <class... A> class Signal { struct Slot { int id; std::function<void(A...)> f; }; std::vector<Slot> slots; int next = 1; public: class Connection { Signal* s; int id; public: Connection(Signal* q, int i) : s(q), id(i) {} void disconnect() { if (s) { auto& v = s->slots; v.erase(std::remove_if(v.begin(), v.end(), [this](const Slot& x) { return x.id == id; }), v.end()); s = nullptr; } } }; template <class F> Connection connect(F f) { slots.push_back({next, std::move(f)}); return {this, next++}; } void operator()(A... a) const { for (const auto& s : slots) s.f(a...); } std::size_t size() const { return slots.size(); } };
struct Button { Signal<int, const std::string&> clicked; Signal<> closed; std::string label; void click(int n) { clicked(n, label); } };
class Logger { std::ostringstream os; public: void note(int n, const std::string& s) { os << s << n << ';'; } std::string text() const { return os.str(); } };
int main() { Button b{{}, {}, "ok"}; Logger l; int total = 0; auto c1 = b.clicked.connect([&](int n, const std::string&) { total += n; }); b.clicked.connect(std::bind(&Logger::note, &l, std::placeholders::_1, std::placeholders::_2)); b.closed.connect([&] { total = -total; }); b.click(3); b.click(4); c1.disconnect(); c1.disconnect(); b.click(5); b.closed(); std::cout << total << ' ' << l.text() << ' ' << b.clicked.size() << b.closed.size() << '\n'; }
