namespace a{ int x=1; namespace b{ int x=2; int f(){ return x+a::x; } } } namespace c=a::b; using a::b::f; int main(){ using namespace a; std::cout<<b::x<<c::x<<f()<<a::x; return 0; }
