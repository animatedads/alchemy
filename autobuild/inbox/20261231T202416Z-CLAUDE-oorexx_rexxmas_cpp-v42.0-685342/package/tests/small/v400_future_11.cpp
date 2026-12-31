 #include <future>
int main(){ std::promise<int> p; std::future<int> f = p.get_future(); p.set_value(7); std::cout << f.valid() << f.get() << f.valid() << '\n'; return 0; }
