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
struct V2 { double x, y; V2 operator+(const V2& o) const { return {x + o.x, y + o.y}; } V2& operator+=(const V2& o) { x += o.x; y += o.y; return *this; } bool operator==(const V2& o) const { return x == o.x && y == o.y; } };
V2 operator*(double k, const V2& v) { return {k * v.x, k * v.y}; }
std::ostream& operator<<(std::ostream& s, const V2& v) { return s << "(" << v.x << "," << v.y << ")"; }
int main() { V2 a{1, 2}, b{3, 4.5}; V2 c = a + 2 * b; a += b; std::cout << c << " " << a << " " << (a == V2{4, 6.5}) << "\n"; return 0; }
