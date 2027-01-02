#include <iostream>
#include <thread>
#include <mutex>
#include <condition_variable>
#include <queue>
#include <vector>
#include <functional>
#include <future>
#include <atomic>
#include <numeric>
class Pool {
  std::vector<std::thread> ts; std::queue<std::function<void()>> q; std::mutex m; std::condition_variable cv; bool stop = false;
public:
  explicit Pool(unsigned n) { for (unsigned i = 0; i < n; ++i) ts.emplace_back([this] { for (;;) { std::function<void()> f; { std::unique_lock lk(m); cv.wait(lk, [this] { return stop || !q.empty(); }); if (stop && q.empty()) return; f = std::move(q.front()); q.pop(); } f(); } }); }
  template<class F> auto submit(F f) -> std::future<decltype(f())> { using R = decltype(f()); auto task = std::make_shared<std::packaged_task<R()>>(std::move(f)); auto fut = task->get_future(); { std::lock_guard lk(m); q.emplace([task] { (*task)(); }); } cv.notify_one(); return fut; }
  ~Pool() { { std::lock_guard lk(m); stop = true; } cv.notify_all(); for (auto& t : ts) t.join(); }
};
int main() {
  std::atomic<int> ran{0}; long total = 0;
  { Pool p(4); std::vector<std::future<long>> fs;
    for (long i = 1; i <= 20; ++i) fs.push_back(p.submit([i, &ran] { ++ran; return i * i; }));
    for (auto& f : fs) total += f.get();
    auto bad = p.submit([]() -> int { throw std::runtime_error("task failed"); });
    try { bad.get(); } catch (const std::exception& e) { std::cout << e.what() << '\n'; } }
  std::cout << total << ' ' << ran.load() << '\n';
}
