#include <iostream>
#include <map>
#include <set>
#include <unordered_set>
#include <string>
#include <vector>
#include <algorithm>
int main() { std::multimap<std::string, int> mm{{"b", 1}, {"a", 2}, {"b", 3}}; mm.insert({"a", 0}); for (auto& [k, v] : mm) std::cout << k << v << ' '; auto [lo, hi] = mm.equal_range("b"); int s = 0; for (auto it = lo; it != hi; ++it) s += it->second; std::cout << s << mm.count("a") << '\n'; std::multiset<int> ms{3, 1, 3, 2}; ms.erase(ms.find(3)); for (int x : ms) std::cout << x; std::cout << ms.count(3) << '\n'; std::unordered_set<std::string> us; for (auto w : {"x", "y", "x"}) if (!us.insert(w).second) std::cout << "dup " << w << '\n'; std::map<std::pair<int, int>, char> grid; grid[{1, 2}] = 'a'; grid[{0, 5}] = 'b'; for (auto& [p, c] : grid) std::cout << p.first << p.second << c << ' '; std::cout << grid.count({1, 2}) << grid.contains({9, 9}) << '\n'; std::set<std::string, std::greater<>> d{"a", "c", "b"}; std::cout << *d.begin() << *d.rbegin() << '\n'; }
