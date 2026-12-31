 #include <future>
int main(){ std::future<int> f = std::async(std::launch::deferred, []{ return 1; }); std::future<int> g; g = std::move(f); std::cout << f.valid() << g.valid() << g.get() << '\n'; return 0; }
