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
namespace bank { enum class Cur { GBP, EUR }; std::ostream& operator<<(std::ostream& o, Cur c) { return o << (c == Cur::GBP ? "GBP" : "EUR"); }
struct Entry { int id; Cur cur; long pence; std::string memo; };
class Ledger { std::vector<Entry> es; int next = 1; static inline int ledgers = 0; public: Ledger() { ++ledgers; } int post(Cur c, long p, std::string m) { es.push_back({next, c, p, std::move(m)}); return next++; } std::map<Cur, long> balance() const { std::map<Cur, long> b; for (const auto& e : es) b[e.cur] += e.pence; return b; } bool reverse(int id) { auto it = std::find_if(es.begin(), es.end(), [id](const Entry& e) { return e.id == id; }); if (it == es.end()) return false; Entry copy = *it; copy.pence = -copy.pence; copy.memo = "rev:" + copy.memo; copy.id = next++; es.push_back(copy); return true; } auto begin() const { return es.begin(); } auto end() const { return es.end(); } static int count() { return ledgers; } }; }
int main() { using bank::Cur; bank::Ledger l; l.post(Cur::GBP, 12050, "wages"); int r = l.post(Cur::EUR, -999, "books"); l.post(Cur::GBP, -4025, "rent"); std::cout << l.reverse(r) << l.reverse(77) << ' '; for (const auto& [c, p] : l.balance()) std::cout << c << (p < 0 ? '-' : '+') << std::labs(p) / 100 << '.' << std::setfill('0') << std::setw(2) << std::labs(p) % 100 << ' '; for (const auto& e : l) std::cout << e.id << e.memo << ';'; std::cout << bank::Ledger::count() << '\n'; }
