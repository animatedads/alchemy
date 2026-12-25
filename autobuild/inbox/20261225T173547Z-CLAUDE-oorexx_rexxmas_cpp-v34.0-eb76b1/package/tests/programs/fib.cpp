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
long long fib(int n, std::map<int, long long>& m) { if (n < 2) return n; auto it = m.find(n); if (it != m.end()) return it->second; long long r = fib(n - 1, m) + fib(n - 2, m); m[n] = r; return r; }
int main() { std::map<int, long long> m; std::cout << fib(80, m) << " " << m.size() << "\n"; return 0; }
