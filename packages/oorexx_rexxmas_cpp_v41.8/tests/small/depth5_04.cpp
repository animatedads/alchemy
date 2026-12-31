 #include <atomic>
int main(){ std::atomic<int> hits{0}; std::atomic<bool> done{false}; std::thread w([&] { for (int i = 0; i < 50; ++i) hits.fetch_add(1, std::memory_order_relaxed); done.store(true); }); w.join(); int expected = 50; bool ok = hits.compare_exchange_strong(expected, 0); std::cout << ok << hits.load() << done << expected << std::atomic<int>{}.is_lock_free() << '\n'; return 0; }
