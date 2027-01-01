 #include <functional>
int main(){ int n = 1; auto inc = [](int& x, int by) { x += by; return x; }; auto f = std::bind_front(inc, std::ref(n)); f(2); auto g = std::bind_front(inc, n); g(10); std::cout << n << g(1) << '\n'; return 0; }
