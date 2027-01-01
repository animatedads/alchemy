#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <unordered_map>
template<typename R,typename A> class Memo{ std::function<R(A)> f; std::unordered_map<A,R> c; int miss=0; public: Memo(std::function<R(A)> g):f(std::move(g)){} R operator()(A a){ auto it=c.find(a); if(it!=c.end()) return it->second; ++miss; R r=f(a); c.emplace(a,r); return r; } int misses() const { return miss; } };
int main(){ Memo<long,int>* self=nullptr; Memo<long,int> fib([&](int n)->long{ return n<2?n:(*self)(n-1)+(*self)(n-2); }); self=&fib; std::cout<<fib(50)<<" "<<fib.misses()<<" "<<fib(49)<<fib.misses()<<"\n"; }
