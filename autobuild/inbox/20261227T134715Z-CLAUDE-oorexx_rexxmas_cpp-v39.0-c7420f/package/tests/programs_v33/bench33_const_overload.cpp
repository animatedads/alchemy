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
struct V{int f(){return 1;}int f()const{return 2;}int operator[](int i)const{return i;}}; int main(){V v;const V c;const V&r=v;std::cout<<v.f()<<c.f()<<r.f()<<c[6];}
