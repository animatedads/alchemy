 #include <future>
int main(){ auto f = std::async(std::launch::deferred, []{ std::cout << "a"; return 1; }); std::cout << "b"; std::cout << f.get() << '\n'; return 0; }
