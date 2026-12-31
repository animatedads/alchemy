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
int find(const int* a, int n, int x) { int lo = 0, hi = n - 1; while (lo <= hi) { int m = lo + (hi - lo) / 2; if (a[m] == x) return m; if (a[m] < x) lo = m + 1; else hi = m - 1; } return -1; }
int main() { int a[10]; for (int i = 0; i < 10; i++) a[i] = i * i; std::cout << find(a, 10, 49) << " " << find(a, 10, 50) << " " << sizeof(a) / sizeof(a[0]) << "\n"; char s[] = "abc"; for (char* q = s; *q; ++q) *q = toupper(*q); std::cout << s << "\n"; return 0; }
