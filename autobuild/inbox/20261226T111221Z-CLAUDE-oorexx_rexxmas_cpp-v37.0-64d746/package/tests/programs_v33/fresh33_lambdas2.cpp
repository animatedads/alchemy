#include <iostream>
#include <vector>
#include <functional>
#include <algorithm>
std::function<int()> counter(int from){ return [from]() mutable { return from++; }; }
template<typename F> auto twice(F f){ return [f](int x){ return f(f(x)); }; }
int main(){ auto a=counter(5); auto b=a; std::cout<<a()<<a()<<b()<<" "; auto t=twice([](int x){ return x*3; }); std::cout<<t(2)<<" "; std::vector<std::function<int(int)>> v; for(int k=1;k<4;k++) v.push_back([k](int x){ return x+k; }); int s=0; for(auto& f:v) s=f(s); std::cout<<s<<" "; std::vector<int> n{5,2,8,1}; std::sort(n.begin(),n.end(),std::greater<int>()); for(int x:n) std::cout<<x; std::cout<<" "<<std::any_of(n.begin(),n.end(),[](int x){ return x>7; })<<"\n"; return 0; }
