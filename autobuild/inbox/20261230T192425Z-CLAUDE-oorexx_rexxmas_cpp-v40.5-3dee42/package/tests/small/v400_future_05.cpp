 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []{ return 2.5; }); auto g = std::async(std::launch::deferred, []{ std::cout << "v"; }); g.get(); std::cout << f.get() << '\n'; return 0; }
