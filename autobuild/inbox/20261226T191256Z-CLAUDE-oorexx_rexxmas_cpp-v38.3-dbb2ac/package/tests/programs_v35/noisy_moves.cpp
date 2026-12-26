#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <numeric>
#include <sstream>
#include <iomanip>
#include <optional>
#include <array>
#include <queue>
#include <stack>
#include <deque>
#include <list>
#include <unordered_map>
#include <unordered_set>
#include <variant>
#include <tuple>
#include <cmath>
#include <cstdint>
#include <stdexcept>
#include <type_traits>
#include <utility>
#include <cassert>
#include <climits>
#include <chrono>
struct N { std::string id; static int live; explicit N(std::string s) : id(std::move(s)) { ++live; std::cout << '+' << id << ' '; } N(const N& o) : id(o.id + "c") { ++live; std::cout << 'c' << id << ' '; } N(N&& o) noexcept : id(std::move(o.id)) { o.id = "-"; ++live; std::cout << 'm' << id << ' '; } N& operator=(N o) { std::swap(id, o.id); std::cout << '=' << id << ' '; return *this; } ~N() { --live; std::cout << '~' << id << ' '; } };
int N::live = 0;
N pass(N n) { n.id += "p"; return n; }
std::vector<N> build() { std::vector<N> v; v.reserve(2); v.emplace_back("a"); v.push_back(N("b")); return v; }
int main() { { N x = pass(N("x")); std::cout << "| "; N y("y"); y = x; std::cout << "| "; y = std::move(x); std::cout << "| "; } std::cout << N::live << '\n'; { auto v = build(); std::cout << "| "; std::map<int, N> m; m.emplace(1, std::move(v[0])); m.insert({2, v[1]}); std::cout << "| "; v.erase(v.begin()); std::cout << "| " << m.at(1).id << m.at(2).id << ' '; } std::cout << N::live << '\n'; }
