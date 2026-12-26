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
template <class T> using Result = std::optional<std::pair<T, std::string_view>>;
template <class T> using Parser = std::function<Result<T>(std::string_view)>;
Parser<char> satisfy(std::function<bool(char)> p) { return [p](std::string_view s) -> Result<char> { if (s.empty() || !p(s[0])) return std::nullopt; return std::pair{s[0], s.substr(1)}; }; }
Parser<char> ch(char c) { return satisfy([c](char d) { return c == d; }); }
template <class T> Parser<std::vector<T>> many(Parser<T> p) { return [p](std::string_view s) -> Result<std::vector<T>> { std::vector<T> out; while (auto r = p(s)) { out.push_back(r->first); s = r->second; } return std::pair{out, s}; }; }
template <class A, class F> auto map_p(Parser<A> p, F f) -> Parser<decltype(f(std::declval<A>()))> { using B = decltype(f(std::declval<A>())); return [p, f](std::string_view s) -> Result<B> { if (auto r = p(s)) return std::pair<B, std::string_view>{f(r->first), r->second}; return std::nullopt; }; }
Parser<int> number() { return [](std::string_view s) -> Result<int> { auto r = many(satisfy([](char c) { return c >= '0' && c <= '9'; }))(s); if (!r || r->first.empty()) return std::nullopt; int n = 0; for (char c : r->first) n = n * 10 + (c - '0'); return std::pair{n, r->second}; }; }
int main() { auto twice = map_p(number(), [](int n) { return n * 2; }); for (std::string_view s : {"21abc", "x"}) { if (auto r = twice(s)) std::cout << r->first << '<' << r->second << "> "; else std::cout << "none "; } auto as = many(ch('a'))("aaab"); std::cout << as->first.size() << as->second << '\n'; }
