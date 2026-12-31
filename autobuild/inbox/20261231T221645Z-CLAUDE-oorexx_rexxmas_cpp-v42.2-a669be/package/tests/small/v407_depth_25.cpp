 void inc(int& x) { ++x; } int add3(int x) { return x + 3; } int apply(int (*f)(int), int v) { return f(v); }
int main(){ void (*fp)(int&) = inc; int n = 1; fp(n); (*fp)(n); void (*table[3])(int&) = {inc, inc, nullptr}; for (auto t : table) if (t) t(n); std::cout << n << apply(add3, 4) << '\n'; return 0; }
