 #include <thread>
int main(){ std::thread t([] { std::cout << (std::this_thread::get_id() != std::thread::id()); }); auto me = std::this_thread::get_id(); auto other = t.get_id(); std::cout << (me == other) << (me == std::this_thread::get_id()); t.join(); std::this_thread::yield(); std::cout << (t.get_id() == std::thread::id()) << '\n'; return 0; }
