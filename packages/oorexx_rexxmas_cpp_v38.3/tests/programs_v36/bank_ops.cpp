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
class Money { long c; public: constexpr explicit Money(long cents = 0) : c(cents) {} friend constexpr Money operator""_eur(long double v); constexpr long cents() const { return c; } Money& operator+=(const Money& o) { c += o.c; return *this; } Money& operator*=(double k) { c = std::lround(static_cast<double>(c) * k); return *this; } friend Money operator+(Money a, const Money& b) { return a += b; } friend Money operator*(Money a, double k) { return a *= k; } Money operator-() const { return Money(-c); } friend bool operator<(const Money& a, const Money& b) { return a.c < b.c; } friend std::ostream& operator<<(std::ostream& os, const Money& m) { char f = os.fill('0'); os << (m.c < 0 ? "-" : "") << std::abs(m.c) / 100 << '.' << std::setw(2) << std::abs(m.c) % 100; os.fill(f); return os; } };
constexpr Money operator""_eur(long double v) { return Money(static_cast<long>(v * 100 + 0.5L)); }
class Account { std::vector<std::pair<std::string, Money>> log; public: Account& operator<<(std::pair<std::string, Money> e) { log.push_back(std::move(e)); return *this; } Money total() const { return std::accumulate(log.begin(), log.end(), Money{}, [](Money t, const auto& e) { return t + e.second; }); } const Money& operator[](std::string_view k) const { auto it = std::find_if(log.begin(), log.end(), [k](const auto& e) { return e.first == k; }); if (it == log.end()) throw std::out_of_range(std::string(k)); return it->second; } explicit operator bool() const { return !(total() < Money{}); } };
int main() { Account a; a << std::pair{std::string("rent"), -Money(75050)} << std::make_pair(std::string("pay"), 1200.75_eur) << std::pair<std::string, Money>("tax", Money(5) * 1.5); std::cout << a.total() << ' ' << a["rent"] << ' ' << a["tax"] << ' ' << (a ? "ok" : "red") << ' '; try { a["x"]; } catch (const std::out_of_range& e) { std::cout << "no " << e.what() << ' '; } std::cout << std::max(a["pay"], a["tax"]) << '|' << std::setw(3) << 7 << '\n'; }
