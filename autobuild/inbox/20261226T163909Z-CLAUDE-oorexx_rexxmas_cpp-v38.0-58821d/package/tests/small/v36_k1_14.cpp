 struct T{ int k; T():k(3){} }; struct A{ int x; T t; }; struct D:A{ int y; };
int main(){ A a{}; std::cout<<a.x<<a.t.k; A b=A(); std::cout<<b.x; std::vector<A> v(1); std::cout<<v[0].x<<v[0].t.k; D d{}; std::cout<<d.x; std::vector<D> w(2); std::cout<<w[0].x<<w[1].y; return 0; }
