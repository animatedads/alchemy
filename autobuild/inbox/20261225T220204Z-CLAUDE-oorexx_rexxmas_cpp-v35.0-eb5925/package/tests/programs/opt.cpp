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
std::optional<double> root(double x) { if (x < 0) return std::nullopt; return std::sqrt(x); }
int main() { for (double x : {2.0, -1.0, 9.0}) { auto r = root(x); if (r) std::cout << *r << " "; else std::cout << "none "; } std::cout << root(-4).value_or(7.5) << "\n"; return 0; }
