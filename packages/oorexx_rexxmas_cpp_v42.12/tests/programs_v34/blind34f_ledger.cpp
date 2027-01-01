#include <iostream>
#include <vector>
#include <string>
#include <unordered_map>
#include <algorithm>
#include <functional>
#include <iomanip>
#include <numeric>
enum class Type { Credit, Debit }; struct Txn { int id; std::string who; Type type; double amount; }; using Pred = std::function<bool(const Txn&)>; Pred operator&&(Pred a, Pred b) { return [=](const Txn& t) { return a(t) && b(t); }; } Pred operator!(Pred a) { return [=](const Txn& t) { return !a(t); }; } Pred by(std::string w) { return [w = std::move(w)](const Txn& t) { return t.who == w; }; } Pred over(double x) { return [x](const Txn& t) { return t.amount > x; }; } const Pred credit = [](const Txn& t) { return t.type == Type::Credit; };
class Ledger { std::vector<Txn> v; int next = 100; public: template <class... A> const Txn& add(A&&... a) { return v.emplace_back(Txn{next++, std::forward<A>(a)...}); } double sum(const Pred& p) const { return std::accumulate(v.begin(), v.end(), 0.0, [&p](double s, const Txn& t) { return p(t) ? s + (t.type == Type::Credit ? t.amount : -t.amount) : s; }); } std::vector<int> ids(const Pred& p) const { std::vector<int> r; for (const auto& t : v) if (p(t)) r.push_back(t.id); return r; } std::size_t purge(const Pred& p) { auto it = std::remove_if(v.begin(), v.end(), p); std::size_t n = v.end() - it; v.erase(it, v.end()); return n; } };
int main() { Ledger l; l.add("ann", Type::Credit, 50.0); l.add("bob", Type::Debit, 20.5); l.add("ann", Type::Debit, 5.25); std::cout << l.add("bob", Type::Credit, 200.0).id << '\n'; std::cout << std::fixed << std::setprecision(2) << l.sum(by("ann")) << ' ' << l.sum(by("bob") && credit) << ' '; for (int i : l.ids(!credit)) std::cout << i << ' '; std::cout << l.purge(over(40) && !by("bob")) << ' ' << l.sum([](const Txn&) { return true; }) << '\n'; }
