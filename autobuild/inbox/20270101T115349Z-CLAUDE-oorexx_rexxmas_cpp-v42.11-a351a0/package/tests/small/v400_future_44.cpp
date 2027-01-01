 #include <future>
int main(){ std::shared_future<int> s = std::async(std::launch::deferred, []{ return 2; }); std::cout << s.get() + s.get() << '\n'; return 0; }
