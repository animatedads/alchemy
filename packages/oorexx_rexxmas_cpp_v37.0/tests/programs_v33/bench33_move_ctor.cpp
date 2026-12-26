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
struct M{int*p;M(int k):p(new int(k)){}M(M&&o)noexcept:p(o.p){o.p=nullptr;}M(const M&)=delete;~M(){std::cout<<(p?"d":"n");delete p;}}; int main(){M a(3);M b(std::move(a));std::cout<<*b.p;}
