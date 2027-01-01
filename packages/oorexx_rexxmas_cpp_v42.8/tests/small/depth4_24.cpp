 #include <thread>
int main(){ int n = 0; auto t1 = std::thread([&n] { for (int i = 0; i < 100; ++i) ++n; }); t1.join(); std::cout << n << '\n'; return 0; }
