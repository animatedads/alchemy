#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <queue>
#include <memory>
#include <cstdio>
#include <stdexcept>
struct A{~A(){std::cout<<"a";}}; struct B:A{~B(){std::cout<<"b";}}; int main(){B b; return 0;}
