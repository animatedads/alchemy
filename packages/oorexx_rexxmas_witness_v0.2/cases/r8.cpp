#include <iostream>
struct A{virtual int f(){return 1;}int g(){return f()*10;}};struct B:A{int f(){return 2;}};int main(){B b;A*a=&b;std::cout<<a->f()<<b.g();return 0;}
