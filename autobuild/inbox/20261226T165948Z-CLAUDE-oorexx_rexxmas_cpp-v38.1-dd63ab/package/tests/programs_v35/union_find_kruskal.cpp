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
class Dsu { std::vector<int> p; public: explicit Dsu(int n) : p(n, -1) {} int root(int x) { return p[x] < 0 ? x : p[x] = root(p[x]); } bool join(int a, int b) { a = root(a); b = root(b); if (a == b) return false; if (p[a] > p[b]) std::swap(a, b); p[a] += p[b]; p[b] = a; return true; } int size(int x) { return -p[root(x)]; } };
struct Edge { int a, b, w; auto operator<=>(const Edge& o) const { return std::tuple(w, a, b) <=> std::tuple(o.w, o.a, o.b); } bool operator==(const Edge&) const = default; };
int main() { std::vector<Edge> es{{0, 1, 4}, {1, 2, 8}, {0, 2, 3}, {2, 3, 1}, {3, 4, 4}, {1, 4, 9}, {5, 6, 2}}; std::sort(es.begin(), es.end()); Dsu d(7); int sum = 0; std::string used; for (const auto& [a, b, w] : es) if (d.join(a, b)) { sum += w; used += std::to_string(a) + std::to_string(b) + ' '; } std::cout << used << sum << ' ' << d.size(4) << d.size(6) << ' ' << (es.front() < es.back()) << (es[1] == Edge{5, 6, 2}) << ' '; std::set<int> roots; for (int i = 0; i < 7; ++i) roots.insert(d.root(i)); std::cout << roots.size() << '\n'; }
