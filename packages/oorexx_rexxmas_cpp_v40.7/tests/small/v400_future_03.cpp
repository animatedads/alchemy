 #include <future>
int main(){ std::future<int> f = std::async(std::launch::deferred, [](int a, int b){ return a + b; }, 2, 3); f.wait(); std::cout << f.get() << '\n'; return 0; }
