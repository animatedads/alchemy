#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <numeric>
template<typename T> struct Seq{ std::vector<T> v; template<typename F> auto map(F f) const { Seq<decltype(f(v[0]))> r; for(const auto& x:v) r.v.push_back(f(x)); return r; } template<typename F> Seq filter(F f) const { Seq r; std::copy_if(v.begin(),v.end(),std::back_inserter(r.v),f); return r; } template<typename A,typename F> A fold(A a,F f) const { for(const auto& x:v) a=f(a,x); return a; } };
int main(){ Seq<int> s{{1,2,3,4,5,6}}; auto e=s.filter([](int x){ return x%2==0; }); std::cout<<e.v.size()<<" "<<e.fold(0,std::plus<int>())<<" "; auto h=e.map([](int x){ return x/4.0; }); for(double d:h.v) std::cout<<d<<","; std::cout<<h.fold(std::string("s"),[](std::string a,double d){ return a+(d>1?"+":"-"); })<<"\n"; }
