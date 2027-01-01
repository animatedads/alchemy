 int counter() { thread_local int n = 0; return ++n; }
int main(){ std::cout << counter() << counter(); std::thread t([] { std::cout << counter(); }); t.join(); std::cout << counter() << '\n'; return 0; }
