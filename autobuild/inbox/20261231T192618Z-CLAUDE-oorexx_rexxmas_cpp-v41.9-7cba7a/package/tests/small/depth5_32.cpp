 #include <mutex>
int main(){ std::mutex m, n; std::unique_lock<std::mutex> a(m), b(n); b = std::move(a); std::cout << a.owns_lock() << b.owns_lock() << n.try_lock() << m.try_lock(); std::unique_lock<std::mutex> c(n, std::try_to_lock); std::cout << c.owns_lock() << (bool)c; n.unlock(); std::cout << c.try_lock() << c.owns_lock() << '\n'; return 0; }
