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
struct A{virtual~A(){std::cout<<"A";}virtual int f()const=0;};struct B:A{~B()override{std::cout<<"B";}int f()const override{return 3;}}; int main(){std::vector<std::unique_ptr<A>>v;v.push_back(std::make_unique<B>());v.push_back(std::make_unique<B>());int s=0;for(auto&a:v)s+=a->f();std::cout<<s;v.pop_back();std::cout<<"|";}
