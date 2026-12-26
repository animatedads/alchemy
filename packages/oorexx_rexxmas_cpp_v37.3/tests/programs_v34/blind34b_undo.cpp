#include <iostream>
#include <memory>
#include <stack>
#include <string>
#include <vector>
#include <functional>
class Editor; struct Command { virtual ~Command() = default; virtual void run(Editor&) = 0; virtual void undo(Editor&) = 0; };
class Editor { std::string text; std::vector<std::unique_ptr<Command>> done; std::stack<std::unique_ptr<Command>> undone; public: std::string& buf() { return text; } const std::string& str() const { return text; }
  template<class C, class... A> void exec(A&&... a) { auto c = std::make_unique<C>(std::forward<A>(a)...); c->run(*this); done.push_back(std::move(c)); while (!undone.empty()) undone.pop(); }
  bool undo() { if (done.empty()) return false; auto c = std::move(done.back()); done.pop_back(); c->undo(*this); undone.push(std::move(c)); return true; } bool redo() { if (undone.empty()) return false; auto c = std::move(undone.top()); undone.pop(); c->run(*this); done.push_back(std::move(c)); return true; } };
class Insert : public Command { std::size_t pos; std::string s; public: Insert(std::size_t p, std::string t) : pos(p), s(std::move(t)) {} void run(Editor& e) override { e.buf().insert(pos, s); } void undo(Editor& e) override { e.buf().erase(pos, s.size()); } };
class Erase : public Command { std::size_t pos, n; std::string old; public: Erase(std::size_t p, std::size_t k) : pos(p), n(k) {} void run(Editor& e) override { old = e.buf().substr(pos, n); e.buf().erase(pos, n); } void undo(Editor& e) override { e.buf().insert(pos, old); } };
int main() { Editor e; e.exec<Insert>(0, "hello world"); e.exec<Erase>(5, 6); e.exec<Insert>(5, ", there"); std::cout << e.str() << '\n'; e.undo(); e.undo(); std::cout << e.str() << '\n'; e.redo(); std::cout << e.str() << '\n'; e.exec<Insert>(0, ">"); std::cout << e.redo() << e.str() << '\n'; while (e.undo()) std::cout << '[' << e.str() << ']'; std::cout << '\n'; }
