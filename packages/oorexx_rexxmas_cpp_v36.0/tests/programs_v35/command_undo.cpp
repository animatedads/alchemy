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
class Doc { std::string t; public: void insert(std::size_t p, const std::string& s) { t.insert(p, s); } std::string cut(std::size_t p, std::size_t n) { std::string r = t.substr(p, n); t.erase(p, n); return r; } const std::string& text() const { return t; } };
struct Cmd { virtual void run(Doc&) = 0; virtual void undo(Doc&) = 0; virtual bool merge(const Cmd&) { return false; } virtual ~Cmd() = default; };
class Ins : public Cmd { std::size_t p; std::string s; public: Ins(std::size_t a, std::string b) : p(a), s(std::move(b)) {} void run(Doc& d) override { d.insert(p, s); } void undo(Doc& d) override { d.cut(p, s.size()); } bool merge(const Cmd& c) override { if (auto* o = dynamic_cast<const Ins*>(&c); o && o->p == p + s.size()) { s += o->s; return true; } return false; } };
class Del : public Cmd { std::size_t p, n; std::string saved; public: Del(std::size_t a, std::size_t b) : p(a), n(b) {} void run(Doc& d) override { saved = d.cut(p, n); } void undo(Doc& d) override { d.insert(p, saved); } };
class Editor { Doc d; std::vector<std::unique_ptr<Cmd>> done, undone; public: template <class C, class... A> Editor& apply(A&&... a) { auto c = std::make_unique<C>(std::forward<A>(a)...); c->run(d); undone.clear(); if (done.empty() || !done.back()->merge(*c)) done.push_back(std::move(c)); return *this; } bool undo() { if (done.empty()) return false; done.back()->undo(d); undone.push_back(std::move(done.back())); done.pop_back(); return true; } bool redo() { if (undone.empty()) return false; undone.back()->run(d); done.push_back(std::move(undone.back())); undone.pop_back(); return true; } std::string state() const { return d.text() + '/' + std::to_string(done.size()) + std::to_string(undone.size()); } };
int main() { Editor e; e.apply<Ins>(0, "Hello").apply<Ins>(5u, std::string(" world")).apply<Del>(0, 6).apply<Ins>(5, "!"); std::cout << e.state() << ' '; while (e.undo()) std::cout << e.state() << ' '; e.redo(); e.redo(); std::cout << e.state() << ' '; e.apply<Ins>(0, ">"); std::cout << e.state() << e.redo() << '\n'; }
