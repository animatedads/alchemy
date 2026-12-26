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
class Sudoku {
    std::array<std::array<int, 4>, 4> g{};
    bool fits(int r, int c, int v) const {
        for (int i = 0; i < 4; ++i)
            if (g[r][i] == v || g[i][c] == v || g[r / 2 * 2 + i / 2][c / 2 * 2 + i % 2] == v) return false;
        return true;
    }
public:
    explicit Sudoku(const std::string& s) { for (std::size_t i = 0; i < s.size(); ++i) g[i / 4][i % 4] = s[i] == '.' ? 0 : s[i] - '0'; }
    bool solve() {
        for (int r = 0; r < 4; ++r) for (int c = 0; c < 4; ++c) {
            if (g[r][c]) continue;
            for (int v = 1; v <= 4; ++v) { if (!fits(r, c, v)) continue; g[r][c] = v; if (solve()) return true; g[r][c] = 0; }
            return false;
        }
        return true;
    }
    friend std::ostream& operator<<(std::ostream& os, const Sudoku& s) { for (auto& row : s.g) { for (int v : row) os << v; os << '\n'; } return os; }
};
int main() { Sudoku s("1...." "..3.4..2..."); std::cout << s.solve() << '\n' << s; }
