struct B{ virtual void f(int k=1){ std::cout<<"B"<<k; } virtual ~B(){} }; struct D:B{ void f(int k=2) override { std::cout<<"D"<<k; } };
int main(){ B* b=new D; b->f(); D d; d.f(); static_cast<B&>(d).f(); delete b; return 0; }
