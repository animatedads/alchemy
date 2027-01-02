// spreadsheet: cells, formulas, dependency order, cycles
#include <algorithm>
#include <cctype>
#include <functional>
#include <iomanip>
#include <iostream>
#include <map>
#include <memory>
#include <optional>
#include <set>
#include <sstream>
#include <stdexcept>
#include <string>
#include <variant>
#include <vector>
struct Ref { int row, col; auto operator<=>(const Ref&) const = default; static std::optional<Ref> parse(const std::string& s) { if (s.size() < 2 || !std::isupper((unsigned char)s[0])) return {}; int r = 0; for (std::size_t i = 1; i < s.size(); ++i) { if (!std::isdigit((unsigned char)s[i])) return std::nullopt; r = r * 10 + (s[i] - '0'); } return Ref{r, s[0] - 'A'}; } std::string str() const { return std::string(1, char('A' + col)) + std::to_string(row); } };
class Sheet; struct Node { virtual ~Node() = default; virtual double eval(const Sheet&) const = 0; virtual void refs(std::set<Ref>&) const {} virtual void print(std::ostream&, int prec = 0) const = 0; }; using Ptr = std::unique_ptr<const Node>;
struct Num final : Node { double v; explicit Num(double v) : v(v) {} double eval(const Sheet&) const override { return v; } void print(std::ostream& o, int) const override { o << v; } };
struct Cell final : Node { Ref r; explicit Cell(Ref r) : r(r) {} double eval(const Sheet& s) const override; void refs(std::set<Ref>& o) const override { o.insert(r); } void print(std::ostream& o, int) const override { o << r.str(); } };
struct Bin final : Node { char op; Ptr a, b; Bin(char c, Ptr x, Ptr y) : op(c), a(std::move(x)), b(std::move(y)) {} static int prec(char c) { return c == '+' || c == '-' ? 1 : 2; }
  double eval(const Sheet& s) const override { double x = a->eval(s), y = b->eval(s); switch (op) { case '+': return x + y; case '-': return x - y; case '*': return x * y; case '/': if (y == 0) throw std::domain_error("#DIV/0"); return x / y; } throw std::logic_error("op"); } void refs(std::set<Ref>& o) const override { a->refs(o); b->refs(o); } void print(std::ostream& o, int p) const override { const int m = prec(op); if (m < p) o << '('; a->print(o, m); o << op; b->print(o, m + 1); if (m < p) o << ')'; } };
struct Sum final : Node { Ref a, b; Sum(Ref x, Ref y) : a(x), b(y) {} template <class F> void each(F f) const { for (int r = a.row; r <= b.row; ++r) for (int c = a.col; c <= b.col; ++c) f(Ref{r, c}); } double eval(const Sheet& s) const override; void refs(std::set<Ref>& o) const override { each([&](Ref r) { o.insert(r); }); } void print(std::ostream& o, int) const override { o << "SUM(" << a.str() << ':' << b.str() << ')'; } };
class Parser { std::istringstream in; char peek() { return static_cast<char>((in >> std::ws).peek()); } bool eat(char c) { if (peek() != c) return false; in.get(); return true; } std::string word() { std::string w; while (std::isalnum(in.peek())) w += char(in.get()); return w; } Ref ref() { peek(); auto w = word(); auto r = Ref::parse(w); if (!r) throw std::invalid_argument("#REF " + w); return *r; }
  Ptr atom() { if (eat('(')) { Ptr e = expr(); if (!eat(')')) throw std::invalid_argument("#PAREN"); return e; } if (eat('-')) return std::make_unique<Bin>('-', std::make_unique<Num>(0), atom()); if (char c = peek(); std::isdigit((unsigned char)c) || c == '.') { double d; in >> d; return std::make_unique<Num>(d); } auto w = word(); if (w == "SUM") { if (!eat('(')) throw std::invalid_argument("#SUM"); Ref a = ref(); eat(':'); Ref b = ref(); eat(')'); return std::make_unique<Sum>(a, b); } if (auto r = Ref::parse(w)) return std::make_unique<Cell>(*r); throw std::invalid_argument("#NAME " + w); }
  Ptr term() { Ptr a = atom(); for (;;) if (eat('*')) a = std::make_unique<Bin>('*', std::move(a), atom()); else if (eat('/')) a = std::make_unique<Bin>('/', std::move(a), atom()); else return a; } public: explicit Parser(const std::string& s) : in(s) {} Ptr expr() { Ptr a = term(); while (peek() == '+' || peek() == '-') { char c = char(in.get()); a = std::make_unique<Bin>(c, std::move(a), term()); } return a; } };
class Sheet { struct Entry { Ptr f; mutable std::optional<std::variant<double, std::string>> cache; }; std::map<Ref, Entry> cells_; mutable std::set<Ref> busy_; mutable int evals_ = 0;
public: void set(const std::string& at, const std::string& text) { cells_[Ref::parse(at).value()] = Entry{Parser(text).expr(), {}}; for (auto& [r, e] : cells_) e.cache.reset(); }
  double value(Ref r) const { auto it = cells_.find(r); if (it == cells_.end()) return 0; const Entry& e = it->second; if (!e.cache) { if (!busy_.insert(r).second) throw std::runtime_error("#CYCLE"); struct Out { std::set<Ref>& b; Ref r; ~Out() { b.erase(r); } } out{busy_, r}; ++evals_; try { e.cache = e.f->eval(*this); } catch (const std::exception& x) { e.cache = std::string(x.what()); } } if (auto* s = std::get_if<std::string>(&*e.cache)) throw std::runtime_error(*s); return std::get<double>(*e.cache); }
  void show(std::ostream& o) const { for (const auto& [r, e] : cells_) { o << std::setw(4) << std::left << r.str() << '='; e.f->print(o); o << " -> "; try { o << value(r); } catch (const std::exception& x) { o << x.what(); } std::set<Ref> d; e.f->refs(d); o << " [" << d.size() << "]\n"; } o << evals_ << '\n'; } };
double Cell::eval(const Sheet& s) const { return s.value(r); } double Sum::eval(const Sheet& s) const { double t = 0; each([&](Ref r) { t += s.value(r); }); return t; }
int main() { Sheet s; s.set("A1", "3"); s.set("A2", " (1 + A1)*2"); s.set("B1", "A1-(A2-4)-1/8"); s.set("B2", "SUM(A1:B1) * -2"); s.set("C1", "B1/(A1-3)"); s.set("C2", "C1+1"); s.set("D1", "D2"); s.set("D2", "D1*2"); s.show(std::cout); s.set("A1", "5"); s.show(std::cout); for (const char* bad : {"(1+2", "FOO", "1+a1", "SUM(A1:9)"}) try { s.set("E1", bad); std::cout << "?\n"; } catch (const std::invalid_argument& e) { std::cout << e.what() << '\n'; } }
