#include <iostream>
#include <string>
#include <vector>
#include <map>
#include <set>
#include <algorithm>
#include <memory>
#include <functional>
#include <stdexcept>
#include <sstream>
#include <utility>
struct A{int a=1;};struct B{int b=2;virtual int g(){return b;}};struct C:A,B{int g()override{return a+b;}}; int main(){C c;B*p=&c;p->b=7;std::cout<<p->g()<<c.a<<static_cast<C*>(p)->a;}
