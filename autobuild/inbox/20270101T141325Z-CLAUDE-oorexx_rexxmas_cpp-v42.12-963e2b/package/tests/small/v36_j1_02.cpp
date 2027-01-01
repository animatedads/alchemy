 struct Id{ int id=3; virtual ~Id()=default; }; struct A:virtual Id{ void a(){ ++id; } }; struct C:virtual Id{ void b(){ id*=2; } }; struct X:A,C{};
int main(){ X x; x.a(); x.b(); std::cout<<x.id<<(static_cast<Id*>(static_cast<A*>(&x))==static_cast<Id*>(static_cast<C*>(&x))); std::unique_ptr<Id> p=std::make_unique<X>(); std::cout<<(dynamic_cast<A*>(p.get())!=nullptr); return 0; }
