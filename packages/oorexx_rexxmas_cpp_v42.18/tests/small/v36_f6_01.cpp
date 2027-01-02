 struct Out { static inline int n=0; struct B { int f(){ return ++n; } }; };
int main(){ Out::B b; std::cout<<b.f()<<Out::n; return 0; }
