struct A{ int v; A():v(2){} virtual int f(){ return v; } int g(){ return f()*10; } virtual ~A(){ std::cout<<"~A"; } };
struct B:A{ int f() override { return v+4; }  ~B(){ std::cout<<"~B"; } };
struct C:B{ int f() override { return B::f()+100; }  };
int main(){
 { B b; A& r=b; std::cout<<r.f()<<","<<r.g()<<","<<b.g()<<";"; }
 return 0;
}
