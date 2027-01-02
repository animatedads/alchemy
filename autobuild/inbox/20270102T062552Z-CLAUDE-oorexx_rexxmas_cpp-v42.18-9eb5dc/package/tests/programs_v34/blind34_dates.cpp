#include <iostream>
#include <tuple>
#include <vector>
#include <algorithm>
#include <iomanip>
#include <sstream>
struct Date { int y, m, d; bool operator<(const Date& o) const { return std::tie(y, m, d) < std::tie(o.y, o.m, o.d); } bool operator==(const Date& o) const = default; };
bool leap(int y) { return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0; }
int days(int y, int m) { static const int t[] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}; return m == 2 && leap(y) ? 29 : t[m - 1]; }
Date next(Date a) { if (++a.d > days(a.y, a.m)) { a.d = 1; if (++a.m > 12) { a.m = 1; ++a.y; } } return a; }
std::string iso(const Date& a) { std::ostringstream os; os << std::setfill('0') << std::setw(4) << a.y << '-' << std::setw(2) << a.m << '-' << std::setw(2) << a.d; return os.str(); }
int weekday(Date a) { static int t[] = {0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4}; if (a.m < 3) a.y -= 1; return (a.y + a.y / 4 - a.y / 100 + a.y / 400 + t[a.m - 1] + a.d) % 7; }
std::tuple<int, int, int> parse(const std::string& s) { char c; int y, m, d; std::istringstream(s) >> y >> c >> m >> c >> d; return {y, m, d}; }
int main() {
  Date a{2024, 2, 28}; for (int i = 0; i < 3; ++i) { std::cout << iso(a) << ' ' << weekday(a) << '\n'; a = next(a); }
  std::vector<Date> v{{2025, 1, 1}, {2024, 12, 31}, {2024, 2, 29}}; std::sort(v.begin(), v.end()); for (auto& x : v) std::cout << iso(x) << ' ';
  auto [y, m, d] = parse("1999-12-31"); std::cout << iso(next(Date{y, m, d})) << ' ' << (Date{1, 2, 3} == Date{1, 2, 3}) << '\n';
}
