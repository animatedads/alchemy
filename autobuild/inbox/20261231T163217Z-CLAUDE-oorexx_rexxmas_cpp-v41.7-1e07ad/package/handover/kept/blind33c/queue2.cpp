#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
template<typename T> class Ring{ std::vector<T> b; size_t h=0,c=0; public: explicit Ring(size_t n):b(n){} bool push(T x){ if(c==b.size()) return false; b[(h+c++)%b.size()]=std::move(x); return true; } bool pop(T& out){ if(!c) return false; out=std::move(b[h]); h=(h+1)%b.size(); --c; return true; } size_t size() const { return c; } const T& operator[](size_t i) const { return b[(h+i)%b.size()]; } };
int main(){ Ring<std::string> r(3); for(auto s:{"a","b","c","d"}) std::cout<<r.push(s); std::string x; r.pop(x); std::cout<<x<<r.push("e")<<r.size(); for(size_t i=0;i<r.size();i++) std::cout<<r[i]; while(r.pop(x)) std::cout<<x; std::cout<<r.pop(x)<<x<<"\n"; }
