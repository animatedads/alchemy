#include <iostream>
class Range{ int a,b; public: struct It{ int v; int operator*() const { return v; } It& operator++(){ ++v; return *this; } bool operator!=(const It& o) const { return v!=o.v; } }; Range(int x,int y):a(x),b(y){} It begin() const { return It{a}; } It end() const { return It{b}; } };
int main(){ int s=0; for(int x:Range(1,6)) s+=x*x; std::cout<<s<<" "; Range r(2,4); for(auto it=r.begin();it!=r.end();++it) std::cout<<*it; std::cout<<"\n"; return 0; }
