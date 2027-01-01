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
int main() { const int n = 3; std::vector<std::vector<double>> a(n, std::vector<double>(n)), r(n, std::vector<double>(n, 0)); for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) a[i][j] = i + j * 0.5; for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) for (int k = 0; k < n; k++) r[i][j] += a[i][k] * a[k][j]; for (auto& row : r) { for (double x : row) std::cout << std::setw(7) << std::fixed << std::setprecision(2) << x; std::cout << "\n"; } return 0; }
