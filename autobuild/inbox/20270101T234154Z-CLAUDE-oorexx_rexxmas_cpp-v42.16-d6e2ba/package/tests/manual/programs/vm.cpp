#include <iostream>
#include <vector>
#include <string>
#include <sstream>
#include <map>
#include <variant>
#include <optional>
#include <functional>
#include <stack>
#include <cstdint>
#include <algorithm>
namespace vm {
enum class Op : uint8_t { Push, Add, Sub, Mul, Jnz, Dup, Swap, Pop, Print, Halt, Load, Store };
struct Ins { Op op; int arg{0}; };
std::optional<Op> parse(std::string_view s) {
  static const std::map<std::string_view, Op> t{{"push",Op::Push},{"add",Op::Add},{"sub",Op::Sub},{"mul",Op::Mul},{"jnz",Op::Jnz},{"dup",Op::Dup},{"swap",Op::Swap},{"pop",Op::Pop},{"print",Op::Print},{"halt",Op::Halt},{"load",Op::Load},{"store",Op::Store}};
  if (auto it = t.find(s); it != t.end()) return it->second;
  return std::nullopt;
}
class Machine {
  std::vector<int64_t> st; int64_t reg[4]{}; size_t pc = 0;
  int64_t pop() { auto v = st.back(); st.pop_back(); return v; }
public:
  struct Fault { std::string why; size_t at; };
  std::variant<int64_t, Fault> run(const std::vector<Ins>& code) {
    int steps = 0;
    while (pc < code.size()) {
      const auto& [op, arg] = code[pc++];
      if (++steps > 1000) return Fault{"steps", pc};
      auto need = [&](size_t n) { return st.size() >= n; };
      auto bin = [&](auto f) { auto b = pop(); auto a = pop(); st.push_back(f(a, b)); };
      switch (op) {
        case Op::Push: st.push_back(arg); break;
        case Op::Add: if (!need(2)) return Fault{"under", pc}; bin(std::plus<>{}); break;
        case Op::Sub: bin(std::minus<int64_t>()); break;
        case Op::Mul: bin([](auto a, auto b) { return a * b; }); break;
        case Op::Jnz: if (st.back() != 0) pc = static_cast<size_t>(arg); break;
        case Op::Dup: st.push_back(st.back()); break;
        case Op::Swap: std::swap(st[st.size()-1], st[st.size()-2]); break;
        case Op::Pop: pop(); break;
        case Op::Print: std::cout << st.back() << ' '; break;
        case Op::Load: st.push_back(reg[arg & 3]); break;
        case Op::Store: reg[arg & 3] = pop(); break;
        case Op::Halt: [[fallthrough]];
        default: return st.empty() ? int64_t{0} : st.back();
      }
    }
    return Fault{"fell off", pc};
  }
};
}
int main() {
  std::string src = "push 1\nstore 0\npush 5\ndup\nload 0\nmul\nstore 0\npush 1\nsub\njnz 3\npop\nload 0\nprint\nhalt\n";
  std::vector<vm::Ins> code; std::istringstream in(src); std::string line;
  while (std::getline(in, line)) {
    std::istringstream ls(line); std::string w; int a = 0; ls >> w >> a;
    auto op = vm::parse(w);
    if (!op) { std::cerr << "bad " << w; return 2; }
    code.push_back({*op, a});
  }
  vm::Machine m; auto r = m.run(code);
  std::visit([](auto&& v) { using T = std::decay_t<decltype(v)>; if constexpr (std::is_same_v<T, int64_t>) std::cout << "\nresult " << v << '\n'; else std::cout << "fault " << v.why << '@' << v.at << '\n'; }, r);
  vm::Machine m2; auto r2 = m2.run({{vm::Op::Push, 1}, {vm::Op::Add}});
  if (auto f = std::get_if<vm::Machine::Fault>(&r2)) std::cout << f->why << ' ' << f->at << '\n';
  std::cout << code.size() << ' ' << std::count_if(code.begin(), code.end(), [](const vm::Ins& i) { return i.op == vm::Op::Push; }) << '\n';
  return static_cast<int>(code.size()) % 7;
}
