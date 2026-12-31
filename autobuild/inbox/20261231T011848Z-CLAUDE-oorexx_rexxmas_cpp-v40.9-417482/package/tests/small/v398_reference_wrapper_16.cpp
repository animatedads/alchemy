 void f(std::reference_wrapper<int> r) { r.get() += 10; } std::reference_wrapper<int> g(int& a) { return std::ref(a); } struct H { std::reference_wrapper<int> r; };
int main(){ int x = 1, y = 2; f(x); f(std::ref(y)); std::cout << x << y; auto r = g(x); r.get() = 8; std::cout << x; H h{x}; h.r.get()++; std::cout << x << h.r; return 0; }
