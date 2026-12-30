#include <iostream>
#include <functional>
#include <map>
#include <string>
#include <vector>
class Bus {
  std::map<std::string, std::vector<std::pair<int, std::function<void(const std::string&)>>>> subs; int next = 1;
public:
  int on(const std::string& t, std::function<void(const std::string&)> f) { subs[t].emplace_back(next, std::move(f)); return next++; }
  bool off(int id) { for (auto& [t, v] : subs) for (auto it = v.begin(); it != v.end(); ++it) if (it->first == id) { v.erase(it); return true; } return false; }
  void emit(const std::string& t, const std::string& m) const { auto it = subs.find(t); if (it == subs.end()) return; for (const auto& p : it->second) p.second(m); }
};
struct Counter { int n = 0; void hit(const std::string& m) { n += static_cast<int>(m.size()); } };
int main() {
  Bus bus; Counter c; std::vector<std::string> log;
  int a = bus.on("x", [&log](const std::string& m) { log.push_back("A:" + m); });
  bus.on("x", [&c](const std::string& m) { c.hit(m); });
  bus.on("y", std::bind(&Counter::hit, &c, std::placeholders::_1));
  bus.emit("x", "hello"); bus.emit("y", "abc"); bus.emit("z", "none");
  std::cout << bus.off(a) << bus.off(99); bus.emit("x", "again");
  for (auto& l : log) std::cout << l << ' '; std::cout << c.n << '\n';
}
