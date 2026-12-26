 namespace x{ int f(){ return 1; } namespace y{ int f(){ return 2; } int g(){ return f()+x::f(); } } inline namespace v1{ int h(){ return 4; } } } namespace z=x::y; namespace q{ struct S{}; int k(S){ return 6; } } using q::S; int t=8; 
int main(){ std::cout<<x::y::g()<<x::h()<<z::f()<<k(S{})<<::t; return 0; }
