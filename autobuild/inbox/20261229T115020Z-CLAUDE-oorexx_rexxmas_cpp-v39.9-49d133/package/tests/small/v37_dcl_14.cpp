 auto f(auto x){ return sizeof(x); } auto g(const auto& x){ return x; } auto h(auto a, auto b){ return a + b; } void k(std::integral auto x);
int main(){ std::cout<<f(1)<<f(2.5)<<f("s")<<g(3)<<g(std::string("x"))<<h(1, 2)<<h(1.5, 2); return 0; }
