#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
template<class T> class List{ struct N{ T v; N* n; }; N* h=nullptr; size_t c=0; public: List()=default; List(const List& o){ N** t=&h; for(N* p=o.h;p;p=p->n){ *t=new N{p->v,nullptr}; t=&(*t)->n; ++c; } } List& operator=(List o){ std::swap(h,o.h); std::swap(c,o.c); return *this; } ~List(){ while(h){ N* n=h->n; delete h; h=n; } } void push(const T& x){ h=new N{x,h}; ++c; } void flip(){ N* r=nullptr; while(h){ N* n=h->n; h->n=r; r=h; h=n; } h=r; } class It{ N* p; public: explicit It(N* q):p(q){} T& operator*() const { return p->v; } It& operator++(){ p=p->n; return *this; } bool operator!=(const It& o) const { return p!=o.p; } }; It begin() const { return It(h); } It end() const { return It(nullptr); } size_t size() const { return c; } };
int main(){ List<int> a; for(int i=1;i<=4;i++) a.push(i*i); List<int> b=a; b.flip(); for(int& x:b) x+=1; for(int x:a) std::cout<<x<<" "; for(int x:b) std::cout<<x<<" "; a=b; std::cout<<a.size()<<*a.begin()<<"\n"; }
