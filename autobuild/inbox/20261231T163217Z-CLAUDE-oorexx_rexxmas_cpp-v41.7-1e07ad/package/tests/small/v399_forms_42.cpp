 struct K { int n = 0; int operator()() { return ++n; } };
int main(){ K k; std::function<int()> f = k; std::cout << f() << f() << k() << k.n; std::function<int()> g = f; std::cout << g() << f(); std::function<int()> r = std::ref(k); std::cout << r() << k.n; return 0; }
