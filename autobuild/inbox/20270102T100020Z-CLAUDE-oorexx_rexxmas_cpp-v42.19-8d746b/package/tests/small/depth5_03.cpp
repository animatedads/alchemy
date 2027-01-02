 #include <mutex>
int main(){ std::once_flag f; int n = 0; auto init = [&n] { ++n; }; std::thread a([&] { std::call_once(f, init); }); std::thread b([&] { std::call_once(f, init); }); a.join(); b.join(); std::call_once(f, init); std::cout << n << '\n'; return 0; }
