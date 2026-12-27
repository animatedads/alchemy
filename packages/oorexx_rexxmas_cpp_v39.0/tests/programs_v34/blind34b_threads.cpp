#include <iostream>
#include <vector>
#include <thread>
#include <mutex>
#include <atomic>
#include <future>
#include <numeric>
int main() { std::vector<int> d(100); std::iota(d.begin(), d.end(), 1); std::mutex m; long total = 0; std::vector<std::thread> ts; for (int t = 0; t < 4; ++t) ts.emplace_back([&, t] { long s = 0; for (std::size_t i = t * 25; i < (t + 1) * 25u; ++i) s += d[i]; std::lock_guard<std::mutex> g(m); total += s; }); for (auto& t : ts) t.join(); std::cout << total << '\n'; std::atomic<int> n{0}; { std::thread a([&] { for (int i = 0; i < 50; ++i) ++n; }); std::thread b([&] { for (int i = 0; i < 50; ++i) n.fetch_add(2); }); a.join(); b.join(); } std::cout << n.load() << '\n'; auto f = std::async(std::launch::async, [](int x) { return x * x; }, 12); std::cout << f.get() << '\n'; }
