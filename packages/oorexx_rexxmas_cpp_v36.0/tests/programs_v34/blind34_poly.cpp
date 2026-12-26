#include <iostream>
#include <vector>
#include <string>
#include <variant>
#include <map>
struct Num { double v; }; struct Add; struct Mul;
struct Visitor { virtual void num(const struct NumE&) = 0; virtual void bin(const struct BinE&) = 0; virtual ~Visitor() {} };
struct Expr { virtual void accept(Visitor&) const = 0; virtual ~Expr() {} };
struct NumE : Expr { double v; NumE(double x) : v(x) {} void accept(Visitor& s) const override { s.num(*this); } };
struct BinE : Expr { char op; const Expr *a, *b; BinE(char o, const Expr* x, const Expr* y) : op(o), a(x), b(y) {} void accept(Visitor& s) const override { s.bin(*this); } };
struct Eval : Visitor { double r = 0; void num(const NumE& n) override { r = n.v; } void bin(const BinE& e) override { e.a->accept(*this); double x = r; e.b->accept(*this); switch (e.op) { case '+': r = x + r; break; case '*': r = x * r; break; default: r = x - r; } } };
struct Print : Visitor { std::string s; void num(const NumE& n) override { s += std::to_string((int)n.v); } void bin(const BinE& e) override { s += '('; e.a->accept(*this); s += e.op; e.b->accept(*this); s += ')'; } };
template<class... Ts> struct overloaded : Ts... { using Ts::operator()...; }; template<class... Ts> overloaded(Ts...) -> overloaded<Ts...>;
int main() {
  NumE a(2), b(3), c(4); BinE m('*', &b, &c), s('+', &a, &m); Eval e; Print p; s.accept(e); s.accept(p); std::cout << p.s << '=' << e.r << '\n';
  std::vector<std::variant<int, std::string, double>> v{1, std::string("two"), 3.5};
  for (auto& x : v) std::visit(overloaded{[](int i) { std::cout << "int " << i << '\n'; }, [](const std::string& t) { std::cout << "str " << t << '\n'; }, [](double d) { std::cout << "dbl " << d << '\n'; }}, x);
}
