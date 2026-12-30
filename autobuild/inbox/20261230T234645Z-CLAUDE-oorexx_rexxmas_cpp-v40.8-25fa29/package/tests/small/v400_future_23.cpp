 #include <future>
int main(){ std::promise<int> p; std::future<int> f = p.get_future(); std::thread t([&p]{ p.set_value(3); }); t.join(); std::cout << f.get() << '\n'; return 0; }
