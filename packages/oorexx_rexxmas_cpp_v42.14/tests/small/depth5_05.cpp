 #include <mutex>
int main(){ std::mutex a, b; int x = 0; std::thread t1([&] { std::scoped_lock l(a, b); x += 1; }); std::thread t2([&] { std::scoped_lock l(b, a); x += 2; }); t1.join(); t2.join(); { std::lock(a, b); std::lock_guard<std::mutex> ga(a, std::adopt_lock); std::lock_guard<std::mutex> gb(b, std::adopt_lock); x *= 2; } std::cout << x << '\n'; return 0; }
