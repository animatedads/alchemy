 namespace n { struct S{}; enum class E{A}; int f(S){ return 1; } int g(E){ return 2; } int operator+(S,S){ return 3; } int h(S*){ return 4; } } using n::S; n::S x;
int main(){ std::cout<<f(S{})<<g(n::E::A)<<(n::S{} + n::S{})<<h(&x); return 0; }
