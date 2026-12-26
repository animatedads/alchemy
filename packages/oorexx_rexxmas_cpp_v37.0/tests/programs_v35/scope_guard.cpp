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
template <class F> class [[nodiscard]] Guard { F f; bool on = true; public: explicit Guard(F g) : f(std::move(g)) {} Guard(const Guard&) = delete; Guard& operator=(const Guard&) = delete; Guard(Guard&& o) noexcept : f(std::move(o.f)), on(std::exchange(o.on, false)) {} ~Guard() { if (on) f(); } void dismiss() noexcept { on = false; } };
template <class F> Guard(F) -> Guard<F>;
struct Account { std::string who; long cents; };
struct TransferError : std::runtime_error { int code; TransferError(int c, const std::string& m) : std::runtime_error(m), code(c) {} };
void move_money(Account& a, Account& b, long n) { long before = a.cents; a.cents -= n; Guard undo([&] { a.cents = before; std::cout << "undo "; }); if (a.cents < 0) throw TransferError(7, a.who + " short by " + std::to_string(-a.cents)); if (b.who.empty()) throw std::invalid_argument("nobody"); b.cents += n; undo.dismiss(); }
int main() { Account x{"ann", 500}, y{"bob", 20}, z{"", 0}; for (auto [to, n] : std::vector<std::pair<Account*, long>>{{&y, 200}, {&y, 400}, {&z, 1}}) { try { move_money(x, *to, n); std::cout << "ok "; } catch (const TransferError& e) { std::cout << e.code << ':' << e.what() << ' '; } catch (const std::logic_error& e) { std::cout << "logic " << e.what() << ' '; } std::cout << x.cents << '/' << y.cents << '\n'; } auto g = [] { return Guard([] { std::cout << "end\n"; }); }(); }
