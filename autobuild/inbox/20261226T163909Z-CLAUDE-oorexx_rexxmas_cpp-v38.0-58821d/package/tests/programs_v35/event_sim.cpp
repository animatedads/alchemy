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
struct Event { long at; int id; std::function<void()> act; };
struct Later { bool operator()(const Event& a, const Event& b) const { return std::tie(a.at, a.id) > std::tie(b.at, b.id); } };
class Sim { std::priority_queue<Event, std::vector<Event>, Later> q; long now_ = 0; int next = 0; public: long now() const { return now_; } void after(long d, std::function<void()> f) { q.push({now_ + d, next++, std::move(f)}); } void run(long until) { while (!q.empty() && q.top().at <= until) { Event e = q.top(); q.pop(); now_ = e.at; e.act(); } } std::size_t left() const { return q.size(); } };
class Bank { Sim& sim; int free_; std::queue<int> waiting; std::vector<std::string>& log; void serve(int c) { --free_; log.push_back("s" + std::to_string(c) + "@" + std::to_string(sim.now())); sim.after(5, [this, c] { ++free_; log.push_back("d" + std::to_string(c) + "@" + std::to_string(sim.now())); if (!waiting.empty()) { int n = waiting.front(); waiting.pop(); serve(n); } }); } public: Bank(Sim& s, int tellers, std::vector<std::string>& l) : sim(s), free_(tellers), log(l) {} void arrive(int c) { if (free_ > 0) serve(c); else waiting.push(c); } };
int main() { Sim sim; std::vector<std::string> log; Bank bank(sim, 2, log); for (int i = 0; i < 5; ++i) sim.after(i, [&bank, i] { bank.arrive(i); }); sim.run(12); for (const auto& l : log) std::cout << l << ' '; std::cout << sim.now() << ' ' << sim.left() << '\n'; }
