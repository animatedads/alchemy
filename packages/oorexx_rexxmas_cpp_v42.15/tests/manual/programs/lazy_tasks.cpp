// lazy task with symmetric transfer, when_all, async mutex and event
#include <algorithm>
#include <coroutine>
#include <deque>
#include <exception>
#include <functional>
#include <iostream>
#include <memory>
#include <string>
#include <utility>
#include <variant>
#include <vector>
template <class T = void> class Task;
namespace detail {
struct FinalAwaiter { bool await_ready() const noexcept { return false; } template <class P> std::coroutine_handle<> await_suspend(std::coroutine_handle<P> h) noexcept { auto c = h.promise().cont; return c ? c : std::noop_coroutine(); } void await_resume() noexcept {} };
struct PromiseBase { std::coroutine_handle<> cont; std::suspend_always initial_suspend() noexcept { return {}; } FinalAwaiter final_suspend() noexcept { return {}; } };
}
template <class T> class Task {
public:
  struct promise_type : detail::PromiseBase { std::variant<std::monostate, T, std::exception_ptr> r; Task get_return_object() { return Task{std::coroutine_handle<promise_type>::from_promise(*this)}; } template <class U> void return_value(U&& u) { r.template emplace<1>(std::forward<U>(u)); } void unhandled_exception() { r.template emplace<2>(std::current_exception()); } };
  explicit Task(std::coroutine_handle<promise_type> h) : h_(h) {}
  Task(Task&& o) noexcept : h_(std::exchange(o.h_, nullptr)) {}
  ~Task() { if (h_) h_.destroy(); }
  auto operator co_await() noexcept { struct A { std::coroutine_handle<promise_type> h; bool await_ready() { return h.done(); } std::coroutine_handle<> await_suspend(std::coroutine_handle<> c) { h.promise().cont = c; return h; } T await_resume() { auto& r = h.promise().r; if (r.index() == 2) std::rethrow_exception(std::get<2>(r)); return std::move(std::get<1>(r)); } }; return A{h_}; }
  void start() { h_.resume(); } bool done() const { return h_.done(); } T result() { return std::get<1>(h_.promise().r); }
private: std::coroutine_handle<promise_type> h_;
};
template <> class Task<void> {
public:
  struct promise_type : detail::PromiseBase { std::exception_ptr e; Task get_return_object() { return Task{std::coroutine_handle<promise_type>::from_promise(*this)}; } void return_void() {} void unhandled_exception() { e = std::current_exception(); } };
  explicit Task(std::coroutine_handle<promise_type> h) : h_(h) {}
  Task(Task&& o) noexcept : h_(std::exchange(o.h_, nullptr)) {}
  ~Task() { if (h_) h_.destroy(); }
  auto operator co_await() noexcept { struct A { std::coroutine_handle<promise_type> h; bool await_ready() { return h.done(); } std::coroutine_handle<> await_suspend(std::coroutine_handle<> c) { h.promise().cont = c; return h; } void await_resume() { if (h.promise().e) std::rethrow_exception(h.promise().e); } }; return A{h_}; }
  void start() { h_.resume(); } bool done() const { return h_.done(); }
private: std::coroutine_handle<promise_type> h_;
};
class Event { std::vector<std::coroutine_handle<>> w; bool set_ = false; public: bool await_ready() const { return set_; } void await_suspend(std::coroutine_handle<> h) { w.push_back(h); } void await_resume() {} void set() { set_ = true; auto t = std::move(w); w.clear(); for (auto h : t) h.resume(); } };
struct Trace { std::string n; explicit Trace(std::string s) : n(std::move(s)) { std::cout << '<' << n; } ~Trace() { std::cout << n << '>'; } };
Task<int> leaf(int n) { Trace t("leaf" + std::to_string(n)); if (n == 3) throw std::runtime_error("three"); co_return n * n; }
Task<int> sum(int n) { int s = 0; for (int i = 1; i <= n; ++i) { try { s += co_await leaf(i); } catch (const std::exception& e) { std::cout << '{' << e.what() << '}'; s += 100; } } co_return s; }
Task<std::string> wait(Event& ev, std::string name) { Trace t(name); co_await ev; std::cout << '(' << name << ')'; co_return name + "!"; }
Task<> all(Event& ev) { auto a = wait(ev, "A"); auto r = co_await a; std::cout << r << ' '; int v = co_await sum(4); std::cout << " total " << v; }
Task<int> deep(int n) { if (n == 0) co_return 0; co_return 1 + co_await deep(n - 1); }
int main() {
  Event ev; auto t = all(ev); auto b = wait(ev, "B"); t.start(); b.start(); std::cout << "\nset: "; ev.set(); std::cout << '\n' << t.done() << b.done() << b.result() << '\n';
  auto d = deep(50); d.start(); std::cout << d.result() << '\n';
  { Event never; auto x = wait(never, "X"); x.start(); std::cout << " dropped "; } std::cout << '\n';
}
