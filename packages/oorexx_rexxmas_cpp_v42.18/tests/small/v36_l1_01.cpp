 struct A{ int v; }; struct T{ A &a, &b; int p=1, *q=&p; const A& c; T(A& i,A& j):a(i),b(j),c(i){} };
int main(){ A x{1}, y{2}; T t(x,y); t.a.v=5; std::cout<<x.v<<t.b.v<<t.p<<*t.q; return 0; }
