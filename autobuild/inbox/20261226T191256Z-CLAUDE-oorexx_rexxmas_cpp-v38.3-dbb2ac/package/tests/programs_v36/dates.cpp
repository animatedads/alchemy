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
struct Date { int y; unsigned m, d; static constexpr Date from_days(long z) { z += 719468; const long era = (z >= 0 ? z : z - 146096) / 146097; const unsigned doe = static_cast<unsigned>(z - era * 146097); const unsigned yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365; const long yy = static_cast<long>(yoe) + era * 400; const unsigned doy = doe - (365 * yoe + yoe / 4 - yoe / 100); const unsigned mp = (5 * doy + 2) / 153; const unsigned dd = doy - (153 * mp + 2) / 5 + 1; const unsigned mm = mp < 10 ? mp + 3 : mp - 9; return {static_cast<int>(yy + (mm <= 2)), mm, dd}; } constexpr long days() const { const long yy = y - (m <= 2); const long era = (yy >= 0 ? yy : yy - 399) / 400; const unsigned yoe = static_cast<unsigned>(yy - era * 400); const unsigned doy = (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1; const unsigned doe = yoe * 365 + yoe / 4 - yoe / 100 + doy; return era * 146097 + static_cast<long>(doe) - 719468; } constexpr unsigned weekday() const { long z = days(); return static_cast<unsigned>(z >= -4 ? (z + 4) % 7 : (z + 5) % 7 + 6); } auto operator<=>(const Date&) const = default; };
constexpr Date operator+(Date a, long n) { return Date::from_days(a.days() + n); }
std::ostream& operator<<(std::ostream& o, const Date& x) { auto f = o.fill('0'); o << x.y << '-' << std::setw(2) << x.m << '-' << std::setw(2) << x.d; o.fill(f); return o; }
static_assert(Date{1970, 1, 1}.days() == 0 && Date{2000, 3, 1}.weekday() == 3);
int main() { const char* wd[] = {"Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"}; Date x{2026, 12, 25}; std::cout << x << ' ' << wd[x.weekday()] << ' ' << x + 7 << ' ' << x + -360 << ' ' << (Date{2028, 2, 28} + 1) << ' ' << (Date{1900, 2, 28} + 1).days() << (x > Date{2026, 12, 24}) << wd[Date{1905, 1, 22}.weekday()] << '\n'; }
