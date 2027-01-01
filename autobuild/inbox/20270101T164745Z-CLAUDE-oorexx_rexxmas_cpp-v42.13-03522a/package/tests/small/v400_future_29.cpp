 #include <future>
int main(){ auto f = std::async(std::launch::async | std::launch::deferred, []{ return 1; }); std::cout << f.get() << '\n'; return 0; }
