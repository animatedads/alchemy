#include <utility>
#include <coroutine>
#include <iostream>
#include <map>
#include <memory>
#include <optional>
#include <queue>
#include <stdexcept>
#include <string>
#include <vector>
#include <functional>
template <class T> class Generator {
public:
  struct promise_type {
    std::optional<T> cur; std::exception_ptr err;
    Generator get_return_object() { return Generator(Handle::from_promise(*this)); }
    static std::suspend_always initial_suspend() noexcept { return {}; }
    static std::suspend_always final_suspend() noexcept { return {}; }
    std::suspend_always yield_value(T v) noexcept { cur = std::move(v); return {}; }
    void return_void() noexcept {}
    void unhandled_exception() { err = std::current_exception(); }
    template <class U> std::suspend_never await_transform(U&&) = delete;
  };
  using Handle = std::coroutine_handle<promise_type>;
  explicit Generator(Handle h) : h_(h) {}
  Generator(Generator&& o) noexcept : h_(std::exchange(o.h_, {})) {}
  Generator& operator=(Generator&& o) noexcept { if (this != &o) { if (h_) h_.destroy(); h_ = std::exchange(o.h_, {}); } return *this; }
  ~Generator() { if (h_) h_.destroy(); }
  std::optional<T> next() { if (!h_ || h_.done()) return std::nullopt; h_.promise().cur.reset(); h_.resume(); if (h_.promise().err) std::rethrow_exception(std::exchange(h_.promise().err, nullptr)); return std::move(h_.promise().cur); }
private:
  Handle h_;
};
Generator<std::string> tokens(std::string s) {
  std::string cur;
  for (char c : s) { if (c == ' ') { if (!cur.empty()) co_yield cur; cur.clear(); } else if (c == '!') throw std::invalid_argument("bad '" + cur + "'"); else cur += c; }
  if (!cur.empty()) co_yield cur;
}
Generator<int> primes() { std::vector<int> ps; for (int n = 2;; ++n) { bool p = true; for (int q : ps) if (q * q > n) break; else if (n % q == 0) { p = false; break; } if (p) { ps.push_back(n); co_yield n; } } }
template <class T, class F> Generator<T> where(Generator<T> g, F f) { while (auto v = g.next()) if (f(*v)) co_yield *v; }
class Scheduler {
  struct Item { int at; int seq; std::coroutine_handle<> h; bool operator<(const Item& o) const { return at != o.at ? at > o.at : seq > o.seq; } };
  std::priority_queue<Item> q; int now = 0, seq = 0;
public:
  struct Job { struct promise_type { Job get_return_object() { return {}; } std::suspend_never initial_suspend() { return {}; } std::suspend_never final_suspend() noexcept { return {}; } void return_void() {} void unhandled_exception() { std::terminate(); } }; };
  auto sleep(int d) { struct A { Scheduler& s; int d; bool await_ready() const { return d <= 0; } void await_suspend(std::coroutine_handle<> h) { s.q.push({s.now + d, s.seq++, h}); } int await_resume() { return s.now; } }; return A{*this, d}; }
  void run() { while (!q.empty()) { auto i = q.top(); q.pop(); now = i.at; i.h.resume(); } }
};
Scheduler::Job worker(Scheduler& s, std::string name, int step, int n) { for (int i = 0; i < n; ++i) { int t = co_await s.sleep(step); std::cout << t << ':' << name << i << ' '; } std::cout << name << " done\n"; }
int main() {
  auto t = tokens("alpha  beta gam! x");
  try { while (auto s = t.next()) std::cout << '[' << *s << ']'; } catch (const std::invalid_argument& e) { std::cout << e.what() << '\n'; }
  auto odd = where(primes(), [](int p) { return p % 10 == 3; });
  for (int i = 0; i < 6; ++i) std::cout << *odd.next() << ' ';
  std::cout << '\n';
  std::map<std::string, Generator<int>> m; m.emplace("p", primes()); m.at("p").next(); std::cout << *m.at("p").next() << '\n';
  Scheduler s; worker(s, "a", 3, 3); worker(s, "b", 2, 4); worker(s, "c", 0, 1); s.run();
}
