 struct A { int t; template<class T> A(T x):t(x){} A(const A& o):t(o.t+1){} };
int main(){ A a(3); A b(a); std::cout<<b.t; return 0; }
