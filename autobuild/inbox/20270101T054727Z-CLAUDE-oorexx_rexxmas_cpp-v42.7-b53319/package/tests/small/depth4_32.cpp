 #include <thread>
int main(){ std::thread t; std::cout << t.joinable(); t = std::thread([] { std::cout << "a "; }); std::thread u; u = std::move(t); std::cout << t.joinable() << u.joinable(); u.join(); std::cout << '\n'; return 0; }
