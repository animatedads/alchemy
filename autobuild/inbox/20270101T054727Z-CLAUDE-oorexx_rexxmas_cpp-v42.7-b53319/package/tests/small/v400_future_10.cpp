 #include <future>
int main(){ int n = 0; auto f = std::async(std::launch::deferred, [&n]{ return ++n; }); n = 10; std::cout << f.get() << n << '\n'; return 0; }
