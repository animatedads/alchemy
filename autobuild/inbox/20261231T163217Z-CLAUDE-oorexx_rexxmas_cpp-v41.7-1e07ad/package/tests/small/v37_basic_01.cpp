 namespace a::b::c { int f(){ return 1; } } namespace a::b { int g(){ return c::f()+1; } } namespace a { inline namespace v1 { int h(){ return 3; } } } namespace N { int k = 4; } namespace N { int j = k + 1; }
int main(){ std::cout<<a::b::c::f()<<a::b::g()<<a::v1::h()<<a::h()<<N::k; return 0; }
