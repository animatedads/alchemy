#include <iostream>
#include <queue>
#include <string>
#include <vector>
#include <iomanip>
struct Job { int id, prio, len; std::string name; }; struct ByPrio { bool operator()(const Job& a, const Job& b) const { return a.prio != b.prio ? a.prio < b.prio : a.id > b.id; } };
class Sched { std::priority_queue<Job, std::vector<Job>, ByPrio> q; int next = 1, clock = 0; public: int submit(std::string n, int p, int l) { q.push(Job{next, p, l, std::move(n)}); return next++; } template<class F> void run(int quantum, F&& done) { while (!q.empty()) { Job j = q.top(); q.pop(); int t = std::min(quantum, j.len); clock += t; j.len -= t; if (j.len > 0) { j.prio--; q.push(j); } else done(j, clock); } } };
int main() { Sched s; s.submit("io", 5, 3); s.submit("cpu", 5, 7); s.submit("bg", 1, 2); std::vector<std::pair<std::string, int>> log; s.run(3, [&log](const Job& j, int at) { log.emplace_back(j.name, at); }); for (const auto& [n, t] : log) std::cout << std::setw(4) << n << std::setw(4) << t << '\n'; std::deque<int> d; for (int i = 0; i < 6; ++i) (i % 2 ? d.push_back(i) : d.push_front(i)); for (int x : d) std::cout << x; std::cout << d[2] << d.at(1) << '\n'; }
