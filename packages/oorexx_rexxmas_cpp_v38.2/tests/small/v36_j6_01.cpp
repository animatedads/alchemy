 struct B{ int k=1; virtual int f() const { return k; } virtual ~B(){ std::cout<<"~B"; } }; struct D:B{ int f() const override { return 2; } ~D(){ std::cout<<"~D"; } };
int main(){ D d; B b=d; std::cout<<b.f()<<d.f(); B& r=d; std::cout<<r.f()<<r.B::f(); B* p=new D(d); std::cout<<p->f(); delete p; std::vector<B> v{d}; std::cout<<v[0].f(); return 0; }
