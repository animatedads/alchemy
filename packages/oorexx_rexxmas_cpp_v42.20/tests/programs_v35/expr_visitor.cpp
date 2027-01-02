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
struct Num { double v; }; struct Var { std::string n; }; struct Bin; using Expr = std::variant<Num, Var, std::shared_ptr<Bin>>; struct Bin { char op; Expr l, r; };
template <class... Ts> struct Over : Ts... { using Ts::operator()...; }; template <class... Ts> Over(Ts...) -> Over<Ts...>;
Expr bin(char op, Expr l, Expr r) { return std::make_shared<Bin>(Bin{op, std::move(l), std::move(r)}); }
double eval(const Expr& e, const std::map<std::string, double>& env) { return std::visit(Over{[](const Num& n) { return n.v; }, [&](const Var& v) { return env.at(v.n); }, [&](const std::shared_ptr<Bin>& b) { double x = eval(b->l, env), y = eval(b->r, env); switch (b->op) { case '+': return x + y; case '*': return x * y; default: throw std::invalid_argument(std::string{"op "} + b->op); } }}, e); }
Expr simplify(const Expr& e) { auto* p = std::get_if<std::shared_ptr<Bin>>(&e); if (!p) return e; Expr l = simplify((*p)->l), r = simplify((*p)->r); auto num = [](const Expr& x, double v) { auto* n = std::get_if<Num>(&x); return n && n->v == v; }; if ((*p)->op == '*') { if (num(l, 0) || num(r, 0)) return Num{0}; if (num(l, 1)) return r; if (num(r, 1)) return l; } if ((*p)->op == '+') { if (num(l, 0)) return r; if (num(r, 0)) return l; } return bin((*p)->op, l, r); }
Expr derive(const Expr& e, const std::string& x) { if (std::holds_alternative<Num>(e)) return Num{0}; if (auto* v = std::get_if<Var>(&e)) return Num{v->n == x ? 1.0 : 0.0}; const auto& b = *std::get<std::shared_ptr<Bin>>(e); if (b.op == '+') return bin('+', derive(b.l, x), derive(b.r, x)); return bin('+', bin('*', derive(b.l, x), b.r), bin('*', b.l, derive(b.r, x))); }
std::ostream& operator<<(std::ostream& os, const Expr& e) { std::visit(Over{[&](const Num& n) { os << n.v; }, [&](const Var& v) { os << v.n; }, [&](const std::shared_ptr<Bin>& b) { os << '(' << b->l << b->op << b->r << ')'; }}, e); return os; }
int main() { Expr x = Var{"x"}, y = Var{"y"}; Expr e = bin('+', bin('*', x, x), bin('*', Num{3}, y)); std::cout << e << ' ' << eval(e, {{"x", 2}, {"y", 0.5}}) << ' ' << simplify(derive(e, "x")) << ' ' << simplify(derive(e, "y")) << ' '; try { eval(bin('/', x, y), {{"x", 1}, {"y", 2}}); } catch (const std::invalid_argument& b) { std::cout << b.what() << ' '; } try { eval(y, {}); } catch (const std::out_of_range&) { std::cout << "unbound\n"; } }
