#include <iostream>
#include <string>
#include <string_view>
#include <memory>
#include <map>
#include <cctype>
#include <stdexcept>
struct Expr { virtual ~Expr() = default; virtual double eval(std::map<std::string,double>& env) const = 0; virtual std::string show() const = 0; };
using P = std::unique_ptr<Expr>;
struct Num : Expr { double v; explicit Num(double x) : v(x) {} double eval(std::map<std::string,double>&) const override { return v; } std::string show() const override { auto s = std::to_string(v); s.erase(s.find_last_not_of('0') + 1); if (s.back() == '.') s.pop_back(); return s; } };
struct Var : Expr { std::string n; Var(std::string s) : n(std::move(s)) {} double eval(std::map<std::string,double>& e) const override { if (auto i = e.find(n); i != e.end()) return i->second; throw std::runtime_error("unbound " + n); } std::string show() const override { return n; } };
struct Bin : Expr { char op; P l, r; Bin(char o, P a, P b) : op{o}, l{std::move(a)}, r{std::move(b)} {}
  double eval(std::map<std::string,double>& e) const override { if (op == '=') { double v = r->eval(e); e[static_cast<Var*>(l.get())->n] = v; return v; } double a = l->eval(e), b = r->eval(e); switch (op) { case '+': return a + b; case '-': return a - b; case '*': return a * b; default: if (b == 0) throw std::domain_error("div0"); return a / b; } }
  std::string show() const override { return "(" + l->show() + op + r->show() + ")"; } };
class Parser {
  std::string_view s; std::size_t i = 0;
  char peek() { while (i < s.size() && std::isspace(static_cast<unsigned char>(s[i]))) ++i; return i < s.size() ? s[i] : '\0'; }
  P primary() { char c = peek(); if (c == '(') { ++i; P e = expr(); if (peek() != ')') throw std::runtime_error("expected )"); ++i; return e; }
    if (std::isdigit(c)) { std::size_t used = 0; double v = std::stod(std::string(s.substr(i)), &used); i += used; return std::make_unique<Num>(v); }
    if (std::isalpha(c)) { std::string n; while (i < s.size() && std::isalnum(s[i])) n += s[i++]; return std::make_unique<Var>(n); }
    throw std::runtime_error(std::string("bad char '") + c + "' at " + std::to_string(i)); }
  P term() { P l = primary(); for (char c = peek(); c == '*' || c == '/'; c = peek()) { ++i; l = std::make_unique<Bin>(c, std::move(l), primary()); } return l; }
  P sum() { P l = term(); while (peek() == '+' || peek() == '-') { char c = s[i++]; l = std::make_unique<Bin>(c, std::move(l), term()); } return l; }
public:
  explicit Parser(std::string_view t) : s(t) {}
  P expr() { P l = sum(); if (peek() == '=') { if (!dynamic_cast<Var*>(l.get())) throw std::runtime_error("bad target"); ++i; return std::make_unique<Bin>('=', std::move(l), expr()); } return l; }
};
int main() {
  std::map<std::string,double> env{{"pi", 3.14159}};
  for (const char* line : {"x = 2*(3+4)", "y=x/4 - 1", "pi*x*x", "1/(y-y)", "z+1", "2 $ 3", "(1+2", "3=4", "a = b = 5", "a*b+x"}) {
    try { auto e = Parser(line).expr(); std::cout << e->show() << " -> " << e->eval(env) << '\n'; }
    catch (const std::domain_error& d) { std::cout << "math: " << d.what() << '\n'; }
    catch (const std::exception& ex) { std::cout << "error: " << ex.what() << '\n'; }
  }
  for (auto& [k, v] : env) std::cout << k << '=' << v << ' ';
}
