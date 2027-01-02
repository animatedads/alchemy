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
int main() { std::vector<bool> s(50, true); s[0] = s[1] = false; for (int i = 2; i * i < 50; i++) if (s[i]) for (int j = i * i; j < 50; j += i) s[j] = false; int c = 0; for (int i = 0; i < 50; i++) if (s[i]) { std::cout << i << " "; c++; } std::cout << "\n" << c << "\n"; return 0; }
