// recurring payments ledger with calendar
#include <algorithm>
#include <chrono>
#include <format>
#include <iostream>
#include <map>
#include <numeric>
#include <ranges>
#include <string>
#include <variant>
#include <vector>
namespace bank {
using namespace std::chrono;
struct Monthly { unsigned on; }; struct Weekly { weekday on; }; struct Once { year_month_day on; };
using Rule = std::variant<Monthly, Weekly, Once>;
template <class... Ts> struct overloaded : Ts... { using Ts::operator()...; };
template <class... Ts> overloaded(Ts...) -> overloaded<Ts...>;
class Plan {
  std::string name_; long pence_; Rule rule_;
public:
  Plan(std::string n, long p, Rule r) : name_(std::move(n)), pence_(p), rule_(r) {}
  const std::string& name() const { return name_; } long pence() const { return pence_; }
  std::vector<sys_days> due(sys_days from, sys_days to) const {
    std::vector<sys_days> out;
    std::visit(overloaded{
      [&](const Monthly& m) { year_month_day a{from}; for (auto ym = a.year() / a.month(); sys_days{ym / 1} <= to; ym += months{1}) { auto d = ym / day{m.on}; if (!d.ok()) d = ym / last; if (sys_days{d} >= from && sys_days{d} <= to) out.push_back(sys_days{d}); } },
      [&](const Weekly& w) { auto d = from; d += w.on - weekday{d}; for (; d <= to; d += days{7}) out.push_back(d); },
      [&](const Once& o) { if (sys_days{o.on} >= from && sys_days{o.on} <= to) out.push_back(sys_days{o.on}); } }, rule_);
    return out;
  }
};
struct Entry { sys_days on; std::string what; long pence; auto key() const { return std::pair{on, what}; } };
}
int main() {
  using namespace std::chrono;
  std::vector<bank::Plan> plans{{"rent", 85000, bank::Monthly{31}}, {"gym", 1250, bank::Weekly{Thursday}}, {"gift", 3999, bank::Once{2024y / February / 14}}};
  const sys_days from = 2024y / 1 / 15, to = 2024y / 3 / 31;
  std::vector<bank::Entry> all;
  for (const auto& p : plans) for (auto d : p.due(from, to)) all.push_back({d, p.name(), p.pence()});
  std::ranges::sort(all, {}, &bank::Entry::key);
  std::map<year_month, long> total; long run = 0;
  for (const auto& e : all) { year_month_day d{e.on}; total[d.year() / d.month()] += e.pence; run += e.pence; std::cout << std::format("{:%d %b %Y %a} {:<5}{:>9.2f}{:>10.2f}\n", d, e.what, e.pence / 100.0, run / 100.0); }
  for (auto& [ym, t] : total) std::cout << ym << ": " << t / 100 << '.' << std::format("{:02}", t % 100) << '\n';
  std::cout << (sys_days{2024y / 12 / 25} - from).count() << " days, leap " << std::boolalpha << year{2024}.is_leap() << '\n';
}
