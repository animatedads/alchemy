#include <iostream>
#include <string>
#include <utility>
template<typename T,int N> class Ring{ T d[N]; int h=0,c=0; public: bool put(const T& x){ if(c==N) return false; d[(h+c++)%N]=x; return true; } T get(){ T x=d[h]; h=(h+1)%N; c--; return x; } int size() const { return c; } };
template<typename A,typename B> struct Pr{ A a; B b; Pr(A x,B y):a(x),b(y){} auto swapped() const { return Pr<B,A>(b,a); } };
template<typename T> T total(T x){ return x; }
template<typename T,typename... R> T total(T x,R... r){ return x+total(r...); }
int main(){ Ring<int,3> r; for(int i=0;i<5;i++) std::cout<<r.put(i*3); std::cout<<" "<<r.get()<<r.get()<<r.size()<<" "; r.put(8); std::cout<<r.get()<<r.get()<<" "; Pr<int,std::string> p(4,"x"); auto q=p.swapped(); std::cout<<q.a<<q.b<<" "<<total(1,2,3,4)<<"\n"; return 0; }
