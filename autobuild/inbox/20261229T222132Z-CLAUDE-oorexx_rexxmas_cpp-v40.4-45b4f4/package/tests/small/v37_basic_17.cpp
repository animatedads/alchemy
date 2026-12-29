 struct A{ struct B{ static constexpr int v = 1; struct C{ static inline int w = 3; int h(){ return v + w; } }; int g(){ return v + f(); } }; static int f(){ return 2; } };
int main(){ std::cout<<A::B::v<<A::f()<<A::B::C::w; A::B b; A::B::C c; std::cout<<b.g()<<c.h(); return 0; }
