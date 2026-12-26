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
struct Hm { int h = 0, m = 0; constexpr int total() const { return h * 60 + m; } static constexpr Hm of(int t) { t = ((t % 1440) + 1440) % 1440; return {t / 60, t % 60}; } constexpr auto operator<=>(const Hm&) const = default; friend constexpr Hm operator+(Hm a, int m) { return of(a.total() + m); } friend constexpr int operator-(Hm a, Hm b) { return a.total() - b.total(); } friend std::ostream& operator<<(std::ostream& o, Hm t) { return o << std::setfill('0') << std::setw(2) << t.h << ':' << std::setw(2) << t.m << std::setfill(' '); } friend std::istream& operator>>(std::istream& i, Hm& t) { char c = 0; if (i >> t.h >> c >> t.m && c != ':') i.setstate(std::ios::failbit); return i; } };
struct Slot { Hm from, to; bool clashes(const Slot& o) const { return from < o.to && o.from < to; } };
int main() { std::istringstream in("09:30 10:45 10:00 11:15 13:05 13:50 23:50 23:59 bad"); std::vector<Slot> v; for (Slot s; in >> s.from >> s.to;) v.push_back(s); std::cout << v.size() << in.eof() << in.fail() << ' '; for (std::size_t i = 0; i < v.size(); ++i) for (std::size_t j = i + 1; j < v.size(); ++j) if (v[i].clashes(v[j])) std::cout << i << 'x' << j << ' '; Hm cur{8, 0}; for (const auto& s : v) { if (cur < s.from) std::cout << cur << '-' << s.from << '(' << s.from - cur << ") "; cur = std::max(cur, s.to); } std::cout << (Hm{23, 50} + 25) << ' ' << (Hm{0, 5} + -10) << ' ' << (Hm{1, 2} == Hm{1, 2}) << '\n'; }
