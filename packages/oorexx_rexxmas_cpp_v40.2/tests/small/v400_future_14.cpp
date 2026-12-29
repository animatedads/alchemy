 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []{ return 1; }); auto g = std::move(f); std::cout << f.valid() << g.valid() << g.get() << '\n'; return 0; }
