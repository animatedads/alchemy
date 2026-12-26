 int f(double){ return 1; } namespace n{ struct S{}; int f(S){ return 3; } int h(){ return f(S{}); } } int k(n::S s){ return f(s); }
int main(){ std::cout<<n::h(); return 0; }
