 namespace { int x = 1; int f(){ return x; } } namespace n { int x = 2; namespace { int y = 3; } int g(){ return y; } }
int main(){ std::cout<<f()<<n::g()<<::x<<n::x; return 0; }
