#include <iostream>
#include <vector>
struct Log{ std::vector<int> v; mutable int reads=0; int at(int i) const { reads++; return v.at(i); } Log& add(int k){ v.push_back(k); return *this; } Log plus(int k) const { Log r=*this; r.add(k); return r; } };
int main(){ Log l; l.add(1).add(2).add(3); const Log c=l.plus(9); std::cout<<c.at(3)<<c.at(0)<<c.reads<<l.v.size()<<c.v.size()<<" "; Log d; d=c; d.add(4); std::cout<<d.v.size()<<d.reads<<" "; std::cout<<l.plus(5).plus(6).v.size()<<"\n"; return 0; }
