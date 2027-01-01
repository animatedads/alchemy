 #include <future>
int main(){ std::packaged_task<int()> t([]{ return 3; }); std::packaged_task<int()> u = std::move(t); auto f = u.get_future(); u(); std::cout << t.valid() << u.valid() << f.get() << '\n'; return 0; }
