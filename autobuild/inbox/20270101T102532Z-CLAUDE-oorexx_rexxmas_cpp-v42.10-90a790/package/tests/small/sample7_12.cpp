int main(){ std::once_flag f; int n = 0; auto g = [&]{ std::call_once(f, [&]{ n += 5; }); }; std::thread t1(g), t2(g); t1.join(); t2.join(); g(); std::cout << n; return 0; }
