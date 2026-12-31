#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <sstream>
#include <iomanip>
#include <stdexcept>
#include <queue>
#include <stack>
#include <functional>
#include <numeric>
#include <optional>
#include <cmath>
int main() { std::vector<std::vector<int>> g{{1, 2}, {3}, {3, 4}, {5}, {5}, {}}; std::vector<int> d(g.size(), -1); std::queue<int> q; q.push(0); d[0] = 0; while (!q.empty()) { int u = q.front(); q.pop(); for (int v : g[u]) if (d[v] < 0) { d[v] = d[u] + 1; q.push(v); } } for (size_t i = 0; i < d.size(); i++) std::cout << i << ":" << d[i] << " "; std::cout << "\n"; return 0; }
