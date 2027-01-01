 struct B{ int v = 1; void f(int){ std::cout<<'i'; } void f(double){ std::cout<<'d'; } void g(){ std::cout<<'g'; } int h(){ return 1; } }; struct D: B{ void f(double){ std::cout<<'D'; } }; struct E: B{ using B::f; void f(const char*){ std::cout<<'s'; } int h(){ return B::h() + 1; } };
int main(){ D d; d.f(1); d.f(1.5); d.B::f(2); d.g(); E e; e.f(3); e.f("s"); std::cout<<d.v<<e.h(); return 0; }
