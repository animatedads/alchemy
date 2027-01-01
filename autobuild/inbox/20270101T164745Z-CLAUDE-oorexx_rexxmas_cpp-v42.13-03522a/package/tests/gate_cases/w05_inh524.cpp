struct A{ int a; A(int k):a(k){ std::cout<<"A"; } ~A(){ std::cout<<"a"; } };
struct M{ int m=7; M(){ std::cout<<"M"; } ~M(){ std::cout<<"m"; } };
struct B:A{ M x; int b; B(int k):A(k+1),b(k){ std::cout<<"B"; } ~B(){ std::cout<<"b"; } int s() const { return a*10+b+x.m; } };
struct C:B{ using B::B; };
int main(){
 { C c(5); std::cout<<c.s()<<c.a; }
 return 0;
}
