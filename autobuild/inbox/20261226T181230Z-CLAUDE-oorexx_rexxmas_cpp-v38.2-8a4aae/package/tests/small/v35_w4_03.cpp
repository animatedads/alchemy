 struct A{ struct I{ int x=1; }; }; struct B{ struct I{ int x=2; double d; }; }; struct D: A{ int f(){ I i; return i.x; } }; template<class T> int sz(){ typename T::I i; return i.x; }
int main(){ D d; std::cout<<d.f()<<sz<A>()<<sz<B>(); return 0; }
