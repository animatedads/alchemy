#include <iostream>
#include <vector>
#include <string>
class Life { std::vector<std::vector<bool>> g; int h, w; public: explicit Life(const std::vector<std::string>& rows) : g(rows.size()), h(static_cast<int>(rows.size())), w(static_cast<int>(rows.front().size())) { for (int y = 0; y < h; ++y) for (char c : rows[y]) g[y].push_back(c == '#'); }
  int near(int y, int x) const { int n = 0; for (int dy = -1; dy <= 1; ++dy) for (int dx = -1; dx <= 1; ++dx) if (dy || dx) n += g[(y + dy + h) % h][(x + dx + w) % w]; return n; }
  void step() { auto next = g; for (int y = 0; y < h; ++y) for (int x = 0; x < w; ++x) { int n = near(y, x); next[y][x] = n == 3 || (g[y][x] && n == 2); } g.swap(next); }
  friend std::ostream& operator<<(std::ostream& os, const Life& l) { for (const auto& r : l.g) { for (bool b : r) os << (b ? '#' : '.'); os << '\n'; } return os; } };
int main() { Life l({".#...", "..#..", "###..", ".....", "....."}); for (int i = 0; i < 4; ++i) l.step(); std::cout << l; }
