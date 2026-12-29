#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
struct Err:std::runtime_error{ int need; Err(const std::string& m,int n):std::runtime_error(m),need(n){} };
class Acc{ std::string o; int b; static int made; public: Acc(std::string n,int k):o(std::move(n)),b(k){ ++made; } void take(int k){ if(k>b) throw Err(o+" short",k-b); b-=k; } void put(int k){ b+=k; } int bal() const { return b; } static int count(){ return made; } };
int Acc::made=0;
void move(Acc& a,Acc& b,int k){ a.take(k); b.put(k); }
int main(){ std::vector<Acc> v; v.reserve(2); v.emplace_back("ann",50); v.emplace_back("bob",20); for(int k:{30,30}){ try{ move(v[0],v[1],k); std::cout<<"ok "; }catch(const Err& e){ std::cout<<e.what()<<e.need<<" "; } } std::cout<<v[0].bal()<<" "<<v[1].bal()<<" "<<Acc::count()<<"\n"; return 0; }
