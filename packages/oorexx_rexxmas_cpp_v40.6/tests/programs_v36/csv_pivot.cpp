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
#include <bitset>
#include <cstddef>
#include <cstdio>
#include <compare>
#include <concepts>
#include <ranges>
#include <string_view>
#include <iterator>
struct Row { std::string region, product; int qty; double price; };
std::vector<std::string> split(const std::string& s, char sep) { std::vector<std::string> r; std::string cur; bool q = false; for (std::size_t i = 0; i < s.size(); ++i) { char c = s[i]; if (q) { if (c == '"' && i + 1 < s.size() && s[i + 1] == '"') { cur += '"'; ++i; } else if (c == '"') q = false; else cur += c; } else if (c == '"') q = true; else if (c == sep) r.push_back(std::move(cur)), cur.clear(); else cur += c; } r.push_back(cur); return r; }
std::istream& operator>>(std::istream& in, Row& r) { std::string line; if (std::getline(in, line)) { auto f = split(line, ','); if (f.size() != 4) { in.setstate(std::ios::failbit); return in; } r = {f[0], f[1], std::stoi(f[2]), std::stod(f[3])}; } return in; }
int main() { std::istringstream in("north,\"nut, hex\",10,0.25\nsouth,bolt,4,1.5\nnorth,bolt,6,1.5\nsouth,\"say \"\"hi\"\"\",1,9\nbad,line\n"); std::vector<Row> rows; for (Row r; in >> r;) rows.push_back(r); std::cout << rows.size() << in.eof() << ' '; std::map<std::string, std::map<std::string, double>> pv; std::set<std::string> cols; for (const auto& r : rows) { pv[r.region][r.product] += r.qty * r.price; cols.insert(r.product); } for (const auto& c : cols) std::cout << '[' << c << ']'; for (const auto& [reg, m] : pv) { std::cout << ' ' << reg; for (const auto& c : cols) { auto it = m.find(c); std::cout << ':' << (it == m.end() ? 0.0 : it->second); } } std::cout << '\n'; }
