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
std::vector<std::string> wrap(std::string_view text, std::size_t width) {
    std::vector<std::string> out; std::string line; std::size_t i = 0;
    while (i < text.size()) {
        auto j = text.find(' ', i); if (j == std::string_view::npos) j = text.size();
        auto word = text.substr(i, j - i);
        if (!line.empty() && line.size() + 1 + word.size() > width) { out.push_back(std::exchange(line, {})); }
        if (!line.empty()) line += ' '; line += word; i = j + 1;
    }
    if (!line.empty()) out.push_back(line); return out;
}
std::string justify(const std::string& s, std::size_t w) {
    auto gaps = std::count(s.begin(), s.end(), ' '); if (!gaps || s.size() >= w) return s;
    auto extra = w - s.size(); std::string r; long k = 0;
    for (char c : s) { r += c; if (c == ' ') { r.append(extra / gaps + (k < static_cast<long>(extra % gaps)), ' '); ++k; } } return r;
}
int main() { for (auto& l : wrap("the quick brown fox jumps over the lazy dog and runs away", 16)) std::cout << '|' << std::left << std::setw(16) << justify(l, 16) << "|\n"; }
