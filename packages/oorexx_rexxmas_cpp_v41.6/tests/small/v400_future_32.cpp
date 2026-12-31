 #include <future>
int main(){ std::future<int> f = std::async(std::launch::deferred, []{ return 1; }); std::future<int> g = std::async(std::launch::deferred, []{ return 2; }); g = std::move(f); std::promise<int> p, q; auto h = q.get_future(); p = std::move(q); p.set_value(9); std::cout << g.get() << h.get() << '\n'; return 0; }
