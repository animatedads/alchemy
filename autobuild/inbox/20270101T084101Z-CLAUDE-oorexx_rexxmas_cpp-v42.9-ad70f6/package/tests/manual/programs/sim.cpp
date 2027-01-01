#include <bits/stdc++.h>
using namespace std;
enum class State { Idle, Busy, Done };
ostream& operator<<(ostream& o, State s) { switch (s) { using enum State; case Idle: return o << "idle"; case Busy: return o << "busy"; case Done: return o << "done"; } return o; }
struct Job { int id, cost, prio; friend bool operator<(const Job& a, const Job& b) { return tie(a.prio, b.id) < tie(b.prio, a.id); } };
struct Worker { string name; State st = State::Idle; optional<Job> cur; int left = 0, done = 0;
  bool take(Job j) { if (st == State::Busy) return false; cur = j; left = j.cost; st = State::Busy; return true; }
  optional<int> tick() { if (st != State::Busy) return nullopt; if (--left == 0) { st = State::Done; ++done; return cur->id; } return {}; } };
int main() {
  priority_queue<Job> q; int id = 0;
  for (auto [c, p] : vector<pair<int,int>>{{3,1},{1,5},{4,2},{2,5},{5,1},{1,3}}) q.push({++id, c, p});
  array<Worker, 2> w{Worker{"a"}, Worker{"b"}};
  vector<string> trace; int t = 0;
  while (!q.empty() || ranges::any_of(w, [](auto& x) { return x.st == State::Busy; })) {
    for (auto& x : w) if (x.st != State::Busy && !q.empty()) { x.take(q.top()); q.pop(); }
    ++t;
    for (auto& x : w) if (auto d = x.tick()) trace.push_back(x.name + ":" + to_string(*d) + "@" + to_string(t));
  }
  for (const auto& s : trace) cout << s << ' ';
  cout << '\n';
  for (auto& x : w) cout << x.name << ' ' << x.st << ' ' << x.done << ' ' << (x.cur ? x.cur->prio : -1) << '\n';
  map<char, set<int>, greater<char>> idx; for (int i = 0; i < 20; ++i) idx["abc"[i % 3]].insert(i * i % 11);
  for (auto& [k, s] : idx) { cout << k << '{'; bool first = true; for (int v : s) { cout << (first ? "" : ",") << v; first = false; } cout << "} "; }
  cout << '\n';
}
