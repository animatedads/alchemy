 #include <functional>
int main(){ int x = 5; auto f = [x, y = x * 2](int z) mutable { x += z; return x + y; }; std::cout << f(1) << f(1) << x; auto g = [](auto a, auto b) { return a < b ? a : b; }; std::function<int(int)> fib = [&fib](int n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }; std::cout << g(2, 3.5) << fib(10) << '\n'; return 0; }
