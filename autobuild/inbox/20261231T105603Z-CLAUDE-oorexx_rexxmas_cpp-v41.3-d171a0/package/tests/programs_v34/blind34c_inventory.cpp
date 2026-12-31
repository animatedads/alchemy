#include <iostream>
#include <map>
#include <set>
#include <string>
#include <vector>
#include <algorithm>
#include <optional>
enum class Kind { Tool, Toy, Food }; std::ostream& operator<<(std::ostream& o, Kind k) { switch (k) { case Kind::Tool: return o << "tool"; case Kind::Toy: return o << "toy"; default: return o << "food"; } }
struct Item { std::string sku; Kind kind; int qty; double price; std::set<std::string> tags; };
class Store { std::map<std::string, Item> items; public: Store& add(Item i) { auto [it, ok] = items.emplace(i.sku, i); if (!ok) it->second.qty += i.qty; return *this; } bool take(const std::string& sku, int n) { auto it = items.find(sku); if (it == items.end() || it->second.qty < n) return false; if ((it->second.qty -= n) == 0) items.erase(it); return true; }
  std::map<Kind, double> worth() const { std::map<Kind, double> w; for (const auto& [s, i] : items) w[i.kind] += i.qty * i.price; return w; } std::vector<const Item*> tagged(const std::string& t) const { std::vector<const Item*> r; for (auto& [s, i] : items) if (i.tags.count(t)) r.push_back(&i); return r; } std::optional<Item> dearest() const { auto it = std::max_element(items.begin(), items.end(), [](const auto& a, const auto& b) { return a.second.price < b.second.price; }); if (it == items.end()) return {}; return it->second; } std::size_t size() const { return items.size(); } };
int main() { Store s; s.add({"h1", Kind::Tool, 3, 12.5, {"steel", "hand"}}).add({"t1", Kind::Toy, 10, 4, {"wood"}}).add({"f1", Kind::Food, 100, 0.5, {}}).add({"h1", Kind::Tool, 2, 12.5, {}}).add({"t2", Kind::Toy, 1, 20, {"wood", "hand"}}); for (auto [k, w] : s.worth()) std::cout << k << ':' << w << ' '; std::cout << s.take("f1", 100) << s.take("f1", 1) << s.take("h1", 9) << s.size() << '\n'; for (auto* i : s.tagged("hand")) std::cout << i->sku << i->qty << ' '; std::cout << s.dearest()->sku << ' ' << Store{}.dearest().has_value() << '\n'; }
