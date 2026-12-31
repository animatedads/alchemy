 #include <future>
int main(){ auto f = std::async([]{ return 7; }); std::cout << f.get() << '\n'; return 0; }
