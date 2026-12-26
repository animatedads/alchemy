#include <iostream>
#include <array>
#include <string>
#include <bitset>
class Sudoku { std::array<std::array<int, 4>, 4> g{}; std::array<std::bitset<5>, 4> row, col, box; int tries = 0; static int b(int r, int c) { return r / 2 * 2 + c / 2; } void put(int r, int c, int v) { g[r][c] = v; row[r].set(v); col[c].set(v); box[b(r, c)].set(v); } void clear(int r, int c) { int v = g[r][c]; g[r][c] = 0; row[r].reset(v); col[c].reset(v); box[b(r, c)].reset(v); }
public: explicit Sudoku(const std::string& s) { for (std::size_t i = 0; i < s.size(); ++i) if (s[i] != '.') put(static_cast<int>(i) / 4, static_cast<int>(i) % 4, s[i] - '0'); } bool solve(int i = 0) { if (i == 16) return true; int r = i / 4, c = i % 4; if (g[r][c]) return solve(i + 1); for (int v = 1; v <= 4; ++v) { if (row[r].test(v) || col[c].test(v) || box[b(r, c)][v]) continue; ++tries; put(r, c, v); if (solve(i + 1)) return true; clear(r, c); } return false; } void print() const { for (const auto& r : g) { for (int v : r) std::cout << v; std::cout << ' '; } std::cout << tries << '\n'; } };
int main() { Sudoku s("1....2..3....4.1"); if (s.solve()) s.print(); else std::cout << "none\n"; Sudoku t("11.............."); std::cout << t.solve() << '\n'; }
