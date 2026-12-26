#include <iostream>
#include <vector>
#include <memory>
#include <string>
struct Conn{ int id; Conn(int k):id(k){ std::cout<<"open"<<id<<" "; } ~Conn(){ std::cout<<"close"<<id<<" "; } };
class Pool{ std::vector<std::unique_ptr<Conn>> idle; int next=1; public: struct Lease{ Pool* p; std::unique_ptr<Conn> c; Lease(Pool* q,std::unique_ptr<Conn> x):p(q),c(std::move(x)){} Lease(Lease&& o):p(o.p),c(std::move(o.c)){ o.p=nullptr; } ~Lease(){ if(p&&c) p->back(std::move(c)); } int id() const { return c->id; } }; Lease get(){ if(idle.empty()) return Lease(this,std::make_unique<Conn>(next++)); auto c=std::move(idle.back()); idle.pop_back(); return Lease(this,std::move(c)); } void back(std::unique_ptr<Conn> c){ idle.push_back(std::move(c)); } size_t size() const { return idle.size(); } };
int main(){ Pool p; { auto a=p.get(); auto b=p.get(); std::cout<<a.id()<<b.id()<<p.size()<<" "; } std::cout<<p.size()<<" "; { auto a=p.get(); std::cout<<a.id()<<p.size()<<" "; } std::cout<<p.size()<<"\n"; return 0; }
