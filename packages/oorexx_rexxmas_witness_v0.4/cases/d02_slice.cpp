#include <iostream>
struct A{int x=1;virtual int f(){return x;}};struct B:A{int f() override{return 9;}};int main(){B b;A a=b;std::cout<<a.f();return 0;}
