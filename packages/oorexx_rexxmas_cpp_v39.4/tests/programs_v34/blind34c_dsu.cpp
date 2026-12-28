#include <iostream>
#include <vector>
#include <numeric>
#include <algorithm>
#include <tuple>
struct Dsu { std::vector<int> p, sz; explicit Dsu(int n) : p(n), sz(n, 1) { std::iota(p.begin(), p.end(), 0); } int find(int x) { return p[x] == x ? x : p[x] = find(p[x]); } bool unite(int a, int b) { a = find(a); b = find(b); if (a == b) return false; if (sz[a] < sz[b]) std::swap(a, b); p[b] = a; sz[a] += sz[b]; return true; } };
int main() { std::vector<std::tuple<int, int, int>> e{{7, 0, 3}, {5, 1, 2}, {8, 0, 1}, {9, 1, 3}, {7, 1, 4}, {5, 2, 4}, {15, 3, 4}, {6, 3, 5}, {8, 4, 5}, {9, 4, 6}, {11, 5, 6}}; std::sort(e.begin(), e.end()); Dsu d(7); int total = 0; for (auto [w, a, b] : e) if (d.unite(a, b)) { total += w; std::cout << a << '-' << b << ' '; } std::cout << total << ' ' << d.sz[d.find(0)] << '\n'; }
