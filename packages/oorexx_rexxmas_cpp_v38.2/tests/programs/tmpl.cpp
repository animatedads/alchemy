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
template <typename T> T biggest(const std::vector<T>& v) { T b = v[0]; for (const T& x : v) if (x > b) b = x; return b; }
template <typename T> class Stack { std::vector<T> d; public: void push(const T& x) { d.push_back(x); } T pop() { if (d.empty()) throw std::runtime_error("empty"); T x = d.back(); d.pop_back(); return x; } bool empty() const { return d.empty(); } size_t size() const { return d.size(); } };
int main() { std::cout << biggest(std::vector<int>{3, 9, 2}) << " " << biggest(std::vector<std::string>{"pear", "apple"}) << "\n"; Stack<int> s; for (int i = 0; i < 4; i++) s.push(i); while (!s.empty()) std::cout << s.pop() << " "; try { s.pop(); } catch (const std::runtime_error& e) { std::cout << e.what() << "\n"; } return 0; }
