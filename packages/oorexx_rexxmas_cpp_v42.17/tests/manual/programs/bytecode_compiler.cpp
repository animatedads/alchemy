// expression compiler to bytecode with templates and visitors
#include <cctype>
#include <charconv>
#include <cstdint>
#include <iostream>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>
enum class Op : std::uint8_t { Push, Load, Store, Add, Sub, Mul, Div, Neg, Lt, Jz, Jmp, Print, Halt };
struct Ins { Op op; std::int32_t arg = 0; };
class ParseError : public std::runtime_error { std::size_t at_; public: ParseError(const std::string& m, std::size_t at) : std::runtime_error(m + " at " + std::to_string(at)), at_(at) {} std::size_t at() const noexcept { return at_; } };
class Compiler {
  std::string_view s_; std::size_t i_ = 0; std::vector<Ins> code_; std::unordered_map<std::string, int> slots_;
  void ws() { while (i_ < s_.size() && std::isspace(static_cast<unsigned char>(s_[i_]))) ++i_; }
  bool eat(std::string_view t) { ws(); if (s_.substr(i_, t.size()) != t) return false; if (std::isalpha(static_cast<unsigned char>(t[0])) && i_ + t.size() < s_.size() && std::isalnum(static_cast<unsigned char>(s_[i_ + t.size()]))) return false; i_ += t.size(); return true; }
  void need(std::string_view t) { if (!eat(t)) throw ParseError("expected '" + std::string(t) + "'", i_); }
  int slot(const std::string& n) { return slots_.try_emplace(n, static_cast<int>(slots_.size())).first->second; }
  std::optional<std::string> name() { ws(); auto b = i_; while (i_ < s_.size() && std::isalpha(static_cast<unsigned char>(s_[i_]))) ++i_; if (b == i_) return std::nullopt; return std::string(s_.substr(b, i_ - b)); }
  void prim() { ws(); if (eat("(")) { expr(); need(")"); } else if (eat("-")) { prim(); emit(Op::Neg); } else if (int v = 0; i_ < s_.size() && std::isdigit(static_cast<unsigned char>(s_[i_]))) { auto [p, ec] = std::from_chars(s_.data() + i_, s_.data() + s_.size(), v); if (ec != std::errc{}) throw ParseError("bad number", i_); i_ = p - s_.data(); emit(Op::Push, v); } else if (auto n = name()) { if (!slots_.contains(*n)) throw ParseError("unknown " + *n, i_); emit(Op::Load, slot(*n)); } else throw ParseError("unexpected", i_); }
  void term() { prim(); for (;;) if (eat("*")) { prim(); emit(Op::Mul); } else if (eat("/")) { prim(); emit(Op::Div); } else return; }
  void sum() { term(); for (;;) if (eat("+")) { term(); emit(Op::Add); } else if (eat("-")) { term(); emit(Op::Sub); } else return; }
  void expr() { sum(); if (eat("<")) { sum(); emit(Op::Lt); } }
  std::size_t emit(Op o, int a = 0) { code_.push_back({o, a}); return code_.size() - 1; }
  void stmt() { if (eat("{")) { while (!eat("}")) stmt(); } else if (eat("while")) { auto top = code_.size(); expr(); auto jz = emit(Op::Jz); stmt(); emit(Op::Jmp, static_cast<int>(top)); code_[jz].arg = static_cast<int>(code_.size()); } else if (eat("print")) { expr(); need(";"); emit(Op::Print); } else if (auto n = name()) { need("="); expr(); need(";"); emit(Op::Store, slot(*n)); } else throw ParseError("statement expected", i_); }
public:
  static std::pair<std::vector<Ins>, std::size_t> compile(std::string_view s) { Compiler c; c.s_ = s; for (c.ws(); c.i_ < s.size(); c.ws()) c.stmt(); c.emit(Op::Halt); return {std::move(c.code_), c.slots_.size()}; }
};
long run(std::span<const Ins> code, std::size_t slots, std::ostream& out) {
  std::vector<long> st, v(slots); long steps = 0; auto pop = [&st] { auto x = st.back(); st.pop_back(); return x; };
  for (std::size_t pc = 0;; ++steps) { const auto [op, a] = code[pc++]; switch (op) { case Op::Push: st.push_back(a); break; case Op::Load: st.push_back(v[a]); break; case Op::Store: v[a] = pop(); break; case Op::Neg: st.back() = -st.back(); break; case Op::Jz: if (!pop()) pc = a; break; case Op::Jmp: pc = a; break; case Op::Print: out << pop() << ' '; break; case Op::Halt: return steps; default: { auto r = pop(), l = pop(); switch (op) { case Op::Add: l += r; break; case Op::Sub: l -= r; break; case Op::Mul: l *= r; break; case Op::Lt: l = l < r; break; case Op::Div: if (!r) throw std::domain_error("division by zero"); l /= r; break; default: throw std::logic_error("op"); } st.push_back(l); } } }
}
int main() {
  for (std::string_view src : {"a = 0; b = 1; while a < 50 { print a; t = a + b; a = b; b = t; }", "x = 3; print (x + 2) * -x / 2; print x < 4;", "print 1 +;", "x = 1; print x / (x - 1);", "while 1 < 2 { print y; }"}) try { auto [code, n] = Compiler::compile(src); auto steps = run(code, n, std::cout); std::cout << "| " << code.size() << " ins, " << steps << " steps\n"; } catch (const ParseError& e) { std::cout << "parse: " << e.what() << " (" << e.at() << ")\n"; } catch (const std::exception& e) { std::cout << "run: " << e.what() << '\n'; }
}
