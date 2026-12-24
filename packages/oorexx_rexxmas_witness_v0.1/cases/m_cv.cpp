#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
struct A{A(){f();} virtual void f(){std::cout<<"A";}}; struct B:A{void f() override{std::cout<<"B";}}; int main(){B b; return 0;}
