 namespace n { int f(int){ return 1; } int f(double){ return 2; } namespace deep { int w = 7; } } namespace m { int g(){ return 3; } } namespace q = m; namespace m { int z = 4; }
int main(){ using n::f; using namespace m; std::cout<<f(1)<<g()<<n::f(2.5)<<q::z; namespace r = n::deep; std::cout<<r::w; return 0; }
