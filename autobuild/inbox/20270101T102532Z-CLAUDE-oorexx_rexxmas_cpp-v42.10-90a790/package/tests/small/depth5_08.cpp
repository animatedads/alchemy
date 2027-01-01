 #include <thread>
int main(){ std::thread t([] {}); auto id = t.get_id(); std::cout << (id == std::this_thread::get_id()) << (id != std::thread::id()) << t.joinable(); t.join(); std::cout << (t.get_id() == std::thread::id()) << '\n'; return 0; }
