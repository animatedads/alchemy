struct A{ int v; A():v(1){} virtual int f(){ return v; } int g(){ return f()*10; } virtual ~A(){ std::cout<<"~A"; } };
struct B:A{ int f() override { return v+1; } int g(){ return 7; } ~B(){ std::cout<<"~B"; } };
struct C:B{ int f() override { return B::f()+100; }  };
int main(){
 { C c; B* q=&c; std::cout<<q->f()<<","<<q->g()<<";"; }
 return 0;
}
