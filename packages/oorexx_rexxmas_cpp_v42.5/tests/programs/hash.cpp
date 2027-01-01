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
unsigned long long fnv(const std::string& s) { unsigned long long h = 14695981039346656037ULL; for (char c : s) { h ^= (unsigned char)c; h *= 1099511628211ULL; } return h; }
int main() { for (std::string s : {"", "a", "hello world"}) std::cout << std::hex << fnv(s) << std::dec << " " << fnv(s) % 1000 << "\n"; return 0; }
