#include <iostream>
#include <memory>
#include <string>
struct Num; struct Add;
struct Visitor{ virtual void see(const Num&)=0; virtual void see(const Add&)=0; virtual ~Visitor()=default; };
struct Node{ virtual void take(Visitor& v) const=0; virtual ~Node()=default; };
struct Num:Node{ int v; Num(int k):v(k){} void take(Visitor& x) const override { x.see(*this); } };
struct Add:Node{ std::unique_ptr<Node> l,r; Add(std::unique_ptr<Node> a,std::unique_ptr<Node> b):l(std::move(a)),r(std::move(b)){} void take(Visitor& x) const override { x.see(*this); } };
struct Print:Visitor{ std::string s; void see(const Num& n) override { s+=std::to_string(n.v); } void see(const Add& a) override { s+="("; a.l->take(*this); s+="+"; a.r->take(*this); s+=")"; } };
struct Eval:Visitor{ int r=0; void see(const Num& n) override { r=n.v; } void see(const Add& a) override { a.l->take(*this); int x=r; a.r->take(*this); r+=x; } };
int main(){ auto t=std::make_unique<Add>(std::make_unique<Num>(2),std::make_unique<Add>(std::make_unique<Num>(3),std::make_unique<Num>(4))); Print p; t->take(p); Eval e; t->take(e); std::cout<<p.s<<"="<<e.r<<"\n"; return 0; }
