 int next() { static thread_local int id = 10; return id++; }
int main(){ std::thread a([] { next(); next(); std::cout << next(); }); a.join(); std::thread b([] { std::cout << next(); }); b.join(); std::cout << next() << next() << '\n'; return 0; }
