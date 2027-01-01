 #include <future>
int main(){ std::future<int> f; std::cout << f.valid() << '\n'; auto g = std::async(std::launch::deferred, []{ return 1; }); std::cout << g.valid(); g.get(); std::cout << g.valid() << '\n'; return 0; }
