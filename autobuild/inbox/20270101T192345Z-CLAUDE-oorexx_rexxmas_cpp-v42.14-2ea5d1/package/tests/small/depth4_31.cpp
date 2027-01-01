 #include <thread>
int main(){ std::thread t([] { std::cout << "in "; }); std::thread u = std::move(t); std::cout << t.joinable() << u.joinable(); u.join(); std::cout << u.joinable() << '\n'; return 0; }
