 struct A{ using V=int; struct In{ using V=double; V y=1.5; }; V x=7; }; struct B{ using V=double; V x; V f(); }; B::V B::f(){ V k=x/2; return k; } struct D:A{ V g(){ V q=7/2.0; return q; } };
int main(){ A a; std::cout<<a.x<<sizeof(a.x)<<A::In{}.y; B b; b.x=2.5; std::cout<<b.x<<b.f(); D d; std::cout<<d.g(); return 0; }
