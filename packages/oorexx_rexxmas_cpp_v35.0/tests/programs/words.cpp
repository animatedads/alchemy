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
int main() { std::string t = "the cat and the dog and the bird"; std::istringstream in(t); std::map<std::string, int> c; std::string w; while (in >> w) c[w]++; for (const auto& [k, v] : c) std::cout << k << "=" << v << " "; std::vector<std::pair<std::string, int>> s(c.begin(), c.end()); std::sort(s.begin(), s.end(), [](const auto& a, const auto& b) { return a.second != b.second ? a.second > b.second : a.first < b.first; }); std::cout << "\n" << s[0].first << s[0].second << "\n"; return 0; }
