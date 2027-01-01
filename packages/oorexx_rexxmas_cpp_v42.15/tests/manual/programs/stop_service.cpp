// service with stop tokens, async mutex coroutine, unicode
#include <chrono>
#include <condition_variable>
#include <coroutine>
#include <functional>
#include <iostream>
#include <list>
#include <map>
#include <memory>
#include <mutex>
#include <queue>
#include <stop_token>
#include <string>
#include <thread>
#include <utility>
#include <vector>
using namespace std::chrono_literals;
struct Job { int id; int cost; bool operator<(const Job& o) const { return cost != o.cost ? cost > o.cost : id > o.id; } };
class Service {
  std::mutex m_; std::condition_variable_any cv_; std::priority_queue<Job> q_; std::vector<std::string> log_; std::jthread w_;
  void loop(std::stop_token st) { for (;;) { std::unique_lock lk(m_); if (!cv_.wait(lk, st, [this] { return !q_.empty(); })) break; Job j = q_.top(); q_.pop(); lk.unlock(); std::this_thread::sleep_for(j.cost * 1ms); lk.lock(); log_.push_back("job" + std::to_string(j.id)); } std::lock_guard lk(m_); log_.push_back("closed"); }
public:
  Service() : w_([this](std::stop_token st) { loop(st); }) {}
  void add(Job j) { { std::lock_guard lk(m_); q_.push(j); } cv_.notify_one(); }
  std::vector<std::string> close() { w_.request_stop(); w_.join(); return std::move(log_); }
};
class CoMutex { bool held_ = false; std::list<std::coroutine_handle<>> w_; public:
  auto lock() { struct A { CoMutex& m; bool await_ready() { return !std::exchange(m.held_, true); } void await_suspend(std::coroutine_handle<> h) { m.w_.push_back(h); } void await_resume() {} }; return A{*this}; }
  void unlock() { if (w_.empty()) { held_ = false; return; } auto h = w_.front(); w_.pop_front(); h.resume(); } };
struct Fire { struct promise_type { Fire get_return_object() { return {}; } std::suspend_never initial_suspend() { return {}; } std::suspend_never final_suspend() noexcept { return {}; } void return_void() {} void unhandled_exception() { std::terminate(); } }; };
struct Timer { static inline std::multimap<int, std::coroutine_handle<>> t; static inline int now; int d; bool await_ready() const { return false; } void await_suspend(std::coroutine_handle<> h) { t.emplace(now + d, h); } void await_resume() const {} static void run() { while (!t.empty()) { auto it = t.begin(); now = it->first; auto h = it->second; t.erase(it); h.resume(); } } };
Fire user(CoMutex& m, char n, int start, int hold) { co_await Timer{start}; co_await m.lock(); std::cout << n << '@' << Timer::now << ' '; co_await Timer{hold}; std::cout << n << "done@" << Timer::now << ' '; m.unlock(); }
std::size_t letters(std::u32string_view s) { std::size_t n = 0; for (char32_t c : s) n += (c >= U'a' && c <= U'z') || c >= 0x80; return n; }
int main() {
  { Service s; s.add({1, 9}); s.add({2, 3}); s.add({3, 5}); std::this_thread::sleep_for(60ms); for (auto& l : s.close()) std::cout << l << ' '; std::cout << '\n'; }
  CoMutex m; user(m, 'a', 0, 5); user(m, 'b', 1, 2); user(m, 'c', 3, 1); user(m, 'd', 20, 1); Timer::run(); std::cout << '\n';
  std::cout << letters(U"na\u00efve caf\u00e9 12") << '\n';
}
