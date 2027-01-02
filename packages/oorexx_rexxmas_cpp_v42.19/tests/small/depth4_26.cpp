 #include <atomic>
int main(){ std::atomic<int> c{0}; c += 5; c.store(c.load() * 2); int e = 10; std::cout << c << c.compare_exchange_strong(e, 1) << c << e << c.fetch_add(2) << c++ << ++c << c.exchange(9) << c << '\n'; return 0; }
