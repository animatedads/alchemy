 struct B{ B(){ f(); g(); } virtual void f(){ std::cout<<"Bf"; } void g(){ f(); } virtual ~B(){ f(); } }; struct D:B{ D(){ f(); } void f() override { std::cout<<"Df"; } ~D(){ g(); } };
int main(){ D d; return 0; }
