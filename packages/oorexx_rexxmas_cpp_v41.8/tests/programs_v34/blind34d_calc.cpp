#include <iostream>
#include <map>
#include <string>
#include <functional>
#include <vector>
#include <sstream>
class Vm { std::vector<long> st; std::map<std::string, std::function<void(Vm&)>> ops; std::map<std::string, std::vector<std::string>> words; public: Vm() { ops = {{"+", [](Vm& v) { auto b = v.pop(), a = v.pop(); v.push(a + b); }}, {"*", [](Vm& v) { auto b = v.pop(), a = v.pop(); v.push(a * b); }}, {"dup", [](Vm& v) { auto a = v.pop(); v.push(a); v.push(a); }}, {"swap", [](Vm& v) { auto b = v.pop(), a = v.pop(); v.push(b); v.push(a); }}, {".", [](Vm& v) { std::cout << v.pop() << ' '; }}}; }
  void push(long x) { st.push_back(x); } long pop() { if (st.empty()) throw std::runtime_error("stack underflow"); long x = st.back(); st.pop_back(); return x; } void word(const std::string& w) { if (auto o = ops.find(w); o != ops.end()) o->second(*this); else if (auto d = words.find(w); d != words.end()) for (auto& x : d->second) word(x); else { std::size_t n = 0; long v = 0; try { v = std::stol(w, &n); } catch (const std::exception&) { n = 0; } if (n != w.size()) throw std::runtime_error("unknown word " + w); push(v); } } void run(const std::string& src) { std::istringstream in(src); std::string w; while (in >> w) { if (w == ":") { std::string name; in >> name; auto& body = words[name]; while (in >> w && w != ";") body.push_back(w); } else word(w); } } };
int main() { Vm v; v.run(": sq dup * ; : cube dup sq * ; 3 sq . 4 cube . 2 5 swap . ."); std::cout << '\n'; for (auto s : {"1 +", "2 foo", "7 7x"}) try { Vm().run(s); } catch (const std::runtime_error& e) { std::cout << e.what() << '\n'; } }
