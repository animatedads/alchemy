 #include <atomic>
int main(){ std::atomic<int> c{0}; std::atomic<bool> f{false}; c.fetch_add(3); c.fetch_sub(1); c |= 4; bool was = f.exchange(true); std::cout << c << was << f << c.load() << (c == 6) << '\n'; return 0; }
