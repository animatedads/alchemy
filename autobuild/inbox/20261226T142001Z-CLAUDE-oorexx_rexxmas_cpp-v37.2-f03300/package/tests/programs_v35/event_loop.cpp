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
using namespace std::chrono_literals;
struct Task { std::chrono::milliseconds due; int prio; std::string name; std::function<void()> run; };
struct Later { bool operator()(const Task& a, const Task& b) const { return std::tie(a.due, b.prio) > std::tie(b.due, a.prio); } };
int main() {
    std::priority_queue<Task, std::vector<Task>, Later> q; auto now = 0ms; std::ostringstream log;
    auto post = [&](std::chrono::milliseconds in, int prio, std::string n, std::function<void()> f = {}) { q.push({now + in, prio, std::move(n), std::move(f)}); };
    post(20ms, 1, "b"); post(10ms, 0, "a", [&] { post(10ms, 5, "a2"); post(5ms, 0, "a1"); }); post(1s, 0, "z");
    while (!q.empty()) { Task t = q.top(); q.pop(); now = t.due; log << t.name << '@' << now.count() << ' '; if (t.run) t.run(); }
    std::cout << log.str() << '\n';
}
