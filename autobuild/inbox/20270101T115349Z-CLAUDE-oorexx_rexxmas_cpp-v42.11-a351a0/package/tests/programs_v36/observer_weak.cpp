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
#include <concepts>
#include <ranges>
#include <string_view>
#include <iterator>
class Subject; struct Observer : std::enable_shared_from_this<Observer> { std::string name; int seen = 0; explicit Observer(std::string n) : name(std::move(n)) {} void watch(Subject& s); void notify(int v) { seen += v; } ~Observer() { std::cout << "~" << name << ' '; } };
class Subject { std::vector<std::weak_ptr<Observer>> obs; public: void add(std::weak_ptr<Observer> w) { obs.push_back(std::move(w)); } int emit(int v) { int n = 0; for (auto it = obs.begin(); it != obs.end();) { if (auto p = it->lock()) { p->notify(v); ++n; ++it; } else it = obs.erase(it); } return n; } std::size_t size() const { return obs.size(); } };
void Observer::watch(Subject& s) { s.add(weak_from_this()); }
int main() { Subject s; auto a = std::make_shared<Observer>("a"); { auto b = std::make_shared<Observer>("b"); a->watch(s); b->watch(s); std::cout << s.emit(2) << ' '; } std::cout << s.size() << s.emit(5) << s.size() << a->seen << ' ' << a.use_count() << ' '; a.reset(); std::cout << s.emit(1) << s.size() << '\n'; }
