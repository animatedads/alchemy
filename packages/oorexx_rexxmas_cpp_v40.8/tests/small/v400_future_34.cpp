 #include <future>
int main(){ std::packaged_task<int(int)> t([](int x){ return x + 1; }); auto f = t.get_future(); std::cout << t.valid(); t(4); std::cout << f.get() << '\n'; return 0; }
