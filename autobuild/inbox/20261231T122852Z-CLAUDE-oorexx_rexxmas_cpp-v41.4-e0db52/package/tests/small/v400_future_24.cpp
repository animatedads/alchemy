 #include <future>
int main(){ std::promise<int> p; std::promise<int> q = std::move(p); auto f = q.get_future(); q.set_value(2); std::cout << f.get() << '\n'; return 0; }
