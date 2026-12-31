 #include <future>
int main(){ std::future<int> f; f = std::async(std::launch::deferred, []{ return 4; }); std::cout << f.valid() << f.get() << '\n'; return 0; }
