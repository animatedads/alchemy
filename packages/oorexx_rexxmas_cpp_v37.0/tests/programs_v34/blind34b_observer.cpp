#include <iostream>
#include <algorithm>
#include <memory>
#include <string>
#include <vector>
#include <map>
struct Observer { virtual ~Observer() = default; virtual void changed(const std::string& k, int v) = 0; };
class Subject { std::vector<std::weak_ptr<Observer>> obs; std::map<std::string, int> vals; public: void attach(const std::shared_ptr<Observer>& o) { obs.push_back(o); } void set(const std::string& k, int v) { auto [it, fresh] = vals.insert({k, v}); if (!fresh && it->second == v) return; it->second = v; for (auto& w : obs) if (auto s = w.lock()) s->changed(k, v); obs.erase(std::remove_if(obs.begin(), obs.end(), [](const auto& w) { return w.expired(); }), obs.end()); } std::size_t watchers() const { return obs.size(); } };
struct Printer : Observer { std::string id; explicit Printer(std::string i) : id(std::move(i)) {} void changed(const std::string& k, int v) override { std::cout << id << ':' << k << '=' << v << '\n'; } }; struct Summer : Observer { int total = 0; void changed(const std::string&, int v) override { total += v; } };
int main() { Subject s; auto p = std::make_shared<Printer>("p"); auto sum = std::make_shared<Summer>(); s.attach(p); s.attach(sum); { auto t = std::make_shared<Printer>("tmp"); s.attach(t); s.set("a", 1); } s.set("a", 1); s.set("a", 5); std::cout << s.watchers() << ' ' << sum->total << '\n'; p.reset(); s.set("b", 2); std::cout << s.watchers() << ' ' << sum->total << ' ' << sum.use_count() << '\n'; }
