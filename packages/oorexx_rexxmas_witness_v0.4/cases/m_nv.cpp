#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
struct A{int f(){return 1;}}; struct B:A{int f(){return 2;}}; int main(){B b; A*p=&b; std::cout<<p->f(); return 0;}
