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
struct Circle; struct Square; struct Group;
struct Visitor { virtual void visit(const Circle&) = 0; virtual void visit(const Square&) = 0; virtual void visit(const Group&) = 0; virtual ~Visitor() = default; };
struct Shape { virtual void accept(Visitor& v) const = 0; virtual ~Shape() = default; };
struct Circle : Shape { int r; explicit Circle(int x) : r(x) {} void accept(Visitor& v) const override { v.visit(*this); } };
struct Square : Shape { int s; explicit Square(int x) : s(x) {} void accept(Visitor& v) const override { v.visit(*this); } };
struct Group : Shape { std::vector<std::shared_ptr<const Shape>> kids; Group(std::initializer_list<std::shared_ptr<const Shape>> l) : kids(l) {} void accept(Visitor& v) const override { v.visit(*this); } };
struct Area : Visitor { double total = 0; void visit(const Circle& c) override { total += 3 * c.r * c.r; } void visit(const Square& s) override { total += s.s * s.s; } void visit(const Group& g) override { for (const auto& k : g.kids) k->accept(*this); } };
struct Dump : Visitor { std::string out; int depth = 0; void visit(const Circle& c) override { out += std::string(depth, '.') + "c" + std::to_string(c.r) + "\n"; } void visit(const Square& s) override { out += std::string(depth, '.') + "s" + std::to_string(s.s) + "\n"; } void visit(const Group& g) override { out += std::string(depth++, '.') + "g\n"; for (const auto& k : g.kids) k->accept(*this); --depth; } };
int main() { auto c = std::make_shared<const Circle>(2); auto g = std::make_shared<const Group>(Group{c, std::make_shared<const Square>(3), std::make_shared<const Group>(Group{c})}); Area a; g->accept(a); Dump d; g->accept(d); std::cout << a.total << ' ' << c.use_count() << '\n' << d.out; }
