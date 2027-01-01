#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
template<int M,int S> struct Q{ double v; explicit constexpr Q(double x):v(x){} Q operator+(Q o) const { return Q(v+o.v); } bool operator<(const Q& o) const { return v<o.v; } };
template<int M,int S,int N,int T> Q<M+N,S+T> operator*(Q<M,S> a,Q<N,T> b){ return Q<M+N,S+T>(a.v*b.v); } template<int M,int S> std::ostream& operator<<(std::ostream& o,const Q<M,S>& q){ return o<<q.v<<"m"<<M<<"s"<<S; }
using Len=Q<1,0>; using Freq=Q<0,-1>;
int main(){ Len a(3),b(4.5); Freq f(2); std::cout<<a+b<<" "<<a*f<<" "<<a*b*f<<" "<<(a<b)<<"\n"; }
