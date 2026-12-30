 struct S { int n; int twice() const { return n * 2; } int add(int k) const { return n + k; } };
int main(){ S s{4}; auto m = std::mem_fn(&S::twice); std::cout << m(s) << std::invoke(&S::twice, s) << std::invoke(&S::n, s); std::function<int(const S&)> fn = &S::twice; std::cout << fn(s); auto b = std::bind(&S::add, &s, std::placeholders::_1); std::cout << b(3); return 0; }
