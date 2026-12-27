#include <iostream>
#include <vector>
#include <queue>
#include <string>
#include <set>
#include <map>
#include <cstdlib>
#include <algorithm>
struct Pos { int r, c; auto operator<=>(const Pos&) const = default; }; const int DR[] = {0, 1, 0, -1}, DC[] = {1, 0, -1, 0};
std::vector<Pos> bfs(const std::vector<std::string>& g, Pos s, Pos t) { std::map<Pos, Pos> prev; std::queue<Pos> q; q.push(s); prev[s] = s; while (!q.empty()) { Pos p = q.front(); q.pop(); if (p == t) break; for (int k = 0; k < 4; ++k) { Pos n{p.r + DR[k], p.c + DC[k]}; if (n.r < 0 || n.c < 0 || n.r >= (int)g.size() || n.c >= (int)g[0].size() || g[n.r][n.c] == '#' || prev.count(n)) continue; prev[n] = p; q.push(n); } } std::vector<Pos> path; if (!prev.count(t)) return path; for (Pos p = t; p != s; p = prev[p]) path.push_back(p); path.push_back(s); std::reverse(path.begin(), path.end()); return path; }
int astar(const std::vector<std::string>& g, Pos s, Pos t) { auto h = [&](Pos p) { return std::abs(p.r - t.r) + std::abs(p.c - t.c); }; using E = std::pair<int, Pos>; std::priority_queue<E, std::vector<E>, std::greater<E>> open; std::map<Pos, int> best{{s, 0}}; open.push({h(s), s}); while (!open.empty()) { auto [f, p] = open.top(); open.pop(); if (p == t) return best[p]; for (int k = 0; k < 4; ++k) { Pos n{p.r + DR[k], p.c + DC[k]}; if (n.r < 0 || n.c < 0 || n.r >= (int)g.size() || n.c >= (int)g[0].size() || g[n.r][n.c] == '#') continue; int d = best[p] + 1; auto it = best.find(n); if (it == best.end() || d < it->second) { best[n] = d; open.emplace(d + h(n), n); } } } return -1; }
int main() { std::vector<std::string> g{"S.#.", "..#.", "...T"}; auto p = bfs(g, {0, 0}, {2, 3}); for (auto& x : p) g[x.r][x.c] = g[x.r][x.c] == '.' ? '*' : g[x.r][x.c]; for (auto& l : g) std::cout << l << '\n'; std::cout << p.size() - 1 << ' ' << astar(g, {0, 0}, {2, 3}) << ' ' << astar({"S#T"}, {0, 0}, {0, 2}) << '\n'; }
