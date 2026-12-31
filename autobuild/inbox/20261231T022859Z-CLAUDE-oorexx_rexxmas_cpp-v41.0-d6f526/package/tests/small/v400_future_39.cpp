 #include <future>
int main(){ std::future<int> f = std::async(std::launch::deferred, []{ std::cout << "once "; return 1; }); std::shared_future<int> s = f.share(); std::shared_future<int> s2 = s; std::cout << f.valid() << s.valid() << s.get() << s2.get() << s.get() << '\n'; return 0; }
