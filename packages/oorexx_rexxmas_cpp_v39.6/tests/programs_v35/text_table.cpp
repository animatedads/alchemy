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
class Table { std::vector<std::vector<std::string>> rows; public: template <class... A> Table& row(const A&... a) { std::vector<std::string> r; auto add = [&r](const auto& x) { std::ostringstream os; os << x; r.push_back(os.str()); }; (add(a), ...); rows.push_back(std::move(r)); return *this; }
    std::string str() const { std::vector<std::size_t> w; for (const auto& r : rows) { if (r.size() > w.size()) w.resize(r.size()); for (std::size_t i = 0; i < r.size(); ++i) w[i] = std::max(w[i], r[i].size()); } std::ostringstream os; auto rule = [&] { os << '+'; for (auto n : w) os << std::string(n + 2, '-') << '+'; os << '\n'; }; rule(); bool head = true; for (const auto& r : rows) { os << '|'; for (std::size_t i = 0; i < w.size(); ++i) { const bool num = i < r.size() && !r[i].empty() && r[i].find_first_not_of("0123456789.-") == std::string::npos; os << ' ' << (num ? std::right : std::left) << std::setw(static_cast<int>(w[i])) << (i < r.size() ? r[i] : "") << " |"; } os << '\n'; if (std::exchange(head, false)) rule(); } rule(); return os.str(); } };
int main() { std::cout << Table().row("name", "n", "avg").row("alpha", 12, 3.5).row("be", 7).row("gamma-ray", 100, -0.25).str(); }
