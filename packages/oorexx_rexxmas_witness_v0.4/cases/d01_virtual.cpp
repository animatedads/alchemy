#include <iostream>
struct A{virtual int f(){return 1;}virtual ~A(){}int g(){return f()*10;}};struct B:A{int f() override{return 2;}};int main(){B b;A*a=&b;A&r=b;std::cout<<a->f()<<r.f()<<b.g();return 0;}
