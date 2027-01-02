#include <atomic>
#include <barrier>
#include <condition_variable>
#include <chrono>
#include <deque>
#include <future>
#include <iostream>
#include <latch>
#include <map>
#include <mutex>
#include <optional>
#include <semaphore>
#include <shared_mutex>
#include <string>
#include <thread>
#include <vector>
template <class T> class Channel {
  std::deque<T> q_; std::mutex m_; std::condition_variable notEmpty_, notFull_; std::size_t cap_; bool closed_ = false;
public:
  explicit Channel(std::size_t c) : cap_(c) {}
  void send(T v) { std::unique_lock lk(m_); notFull_.wait(lk, [&] { return q_.size() < cap_; }); q_.push_back(std::move(v)); notEmpty_.notify_one(); }
  std::optional<T> recv() { std::unique_lock lk(m_); notEmpty_.wait(lk, [&] { return closed_ || !q_.empty(); }); if (q_.empty()) return std::nullopt; T v = std::move(q_.front()); q_.pop_front(); notFull_.notify_one(); return v; }
  void close() { { std::lock_guard lk(m_); closed_ = true; } notEmpty_.notify_all(); }
};
class Cache { mutable std::shared_mutex m_; std::map<int, std::string> d_; public:
  std::string get(int k) { { std::shared_lock r(m_); if (auto it = d_.find(k); it != d_.end()) return it->second; } std::unique_lock w(m_); auto [it, fresh] = d_.try_emplace(k, std::to_string(k * k)); return it->second; }
  std::size_t size() const { std::shared_lock r(m_); return d_.size(); } };
int main() {
  Channel<int> in(2), out(1);
  std::thread src([&] { for (int i = 1; i <= 8; ++i) in.send(i); in.close(); });
  std::thread sq([&] { while (auto v = in.recv()) out.send(*v * *v); out.close(); });
  long sum = 0; while (auto v = out.recv()) { sum += *v; std::cout << *v << ' '; } std::cout << "= " << sum << '\n';
  src.join(); sq.join();
  constexpr int N = 3; std::vector<int> cells(N, 1), next(N); int round = 0;
  std::barrier sync(N, [&]() noexcept { cells.swap(next); ++round; std::cout << "r" << round << ':'; for (int c : cells) std::cout << ' ' << c; std::cout << '\n'; });
  { std::vector<std::jthread> ts; for (int i = 0; i < N; ++i) ts.emplace_back([&, i] { for (int r = 0; r < 4; ++r) { next[i] = cells[i] + cells[(i + 1) % N] * (i + 1); sync.arrive_and_wait(); } }); }
  Cache c; std::latch ready(4); std::vector<std::future<std::string>> fs;
  for (int i = 0; i < 4; ++i) fs.push_back(std::async(std::launch::async, [&, i] { ready.arrive_and_wait(); return c.get(i % 2 + 5); }));
  for (auto& f : fs) std::cout << f.get() << ' '; std::cout << c.size() << '\n';
  std::counting_semaphore<2> slots(2); std::atomic<int> in_{0}, most{0};
  { std::vector<std::jthread> ts; for (int i = 0; i < 5; ++i) ts.emplace_back([&] { slots.acquire(); int n = ++in_; int m = most.load(); while (n > m && !most.compare_exchange_weak(m, n)); std::this_thread::sleep_for(std::chrono::milliseconds(2)); --in_; slots.release(); }); }
  std::cout << "most " << most << '\n';
  std::binary_semaphore ping(1), pong(0); std::string log;
  std::thread a([&] { for (int i = 0; i < 3; ++i) { ping.acquire(); log += "ping "; pong.release(); } }), b([&] { for (int i = 0; i < 3; ++i) { pong.acquire(); log += "pong "; ping.release(); } });
  a.join(); b.join(); std::cout << log << '\n';
}
