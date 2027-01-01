#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
class Poly{ std::vector<int> c; public: Poly(std::initializer_list<int> l):c(l){} explicit Poly(size_t n):c(n,0){} int operator()(int x) const { int r=0; for(auto it=c.rbegin();it!=c.rend();++it) r=r*x+*it; return r; } Poly operator*(const Poly& o) const { Poly r(c.size()+o.c.size()-1); for(size_t i=0;i<c.size();i++) for(size_t j=0;j<o.c.size();j++) r.c[i+j]+=c[i]*o.c[j]; return r; } Poly d() const { Poly r(c.size()>1?c.size()-1:1); for(size_t i=1;i<c.size();i++) r.c[i-1]=c[i]*(int)i; return r; } friend std::ostream& operator<<(std::ostream& o,const Poly& p){ bool any=false; for(int i=(int)p.c.size()-1;i>=0;i--){ if(!p.c[i]) continue; if(any) o<<(p.c[i]<0?"-":"+"); else if(p.c[i]<0) o<<"-"; int a=p.c[i]<0?-p.c[i]:p.c[i]; if(a!=1||!i) o<<a; if(i) o<<"x"; if(i>1) o<<"^"<<i; any=true; } return any?o:o<<0; } };
int main(){ Poly p{1,-3,0,2},q{-1,1}; std::cout<<p<<" ; "<<p*q<<" ; "<<p.d()<<" ; "<<p(2)<<(p*q)(2)<<"\n"; }
