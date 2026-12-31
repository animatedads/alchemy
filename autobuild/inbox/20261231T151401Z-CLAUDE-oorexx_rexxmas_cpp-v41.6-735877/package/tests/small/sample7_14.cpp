 int count() { thread_local int n = 0; return ++n; }
int main(){ std::thread::id a = std::this_thread::get_id(), b; std::thread t([&]{ b = std::this_thread::get_id(); }); auto ti = t.get_id(); t.join(); std::cout << (a == b) << (b == ti) << (t.get_id() == std::thread::id()); std::cout << count() << count(); std::thread u([]{ std::cout << count(); }); u.join(); return 0; }
