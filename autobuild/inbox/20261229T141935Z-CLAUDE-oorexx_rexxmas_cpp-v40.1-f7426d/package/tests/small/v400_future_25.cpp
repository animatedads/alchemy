 int fib(int n) { return n < 2 ? n : fib(n-1) + fib(n-2); }
int main(){ auto f = std::async(std::launch::deferred, fib, 15); auto g = std::async(std::launch::deferred, fib, 10); std::cout << f.get() + g.get() << '\n'; return 0; }
