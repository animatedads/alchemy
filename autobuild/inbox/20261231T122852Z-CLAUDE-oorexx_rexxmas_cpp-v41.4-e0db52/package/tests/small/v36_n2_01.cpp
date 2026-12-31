 int f(int){ return 1; } namespace n{ int f(int){ return 2; } int h(){ return f(0)*10+::f(0); } namespace m{ int g(){ return f(5); } } }
int main(){ std::cout<<n::h()<<f(1)<<n::m::g(); return 0; }
