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
int main() { std::vector<int> v(6); std::iota(v.begin(), v.end(), 1); int k = 3; std::transform(v.begin(), v.end(), v.begin(), [k](int x) { return x * k; }); std::cout << std::accumulate(v.begin(), v.end(), 0) << " " << std::count_if(v.begin(), v.end(), [](int x) { return x % 2 == 0; }) << "\n"; std::function<int(int)> f = [&f](int n) { return n <= 1 ? 1 : n * f(n - 1); }; std::cout << f(10) << "\n"; auto it = std::find(v.begin(), v.end(), 9); std::cout << (it - v.begin()) << "\n"; return 0; }
