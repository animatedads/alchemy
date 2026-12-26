#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
struct Num; struct Add; struct Mul; struct Vis{ virtual void on(const Num&)=0; virtual void on(const Add&)=0; virtual void on(const Mul&)=0; virtual ~Vis()=default; };
struct Ex{ virtual void take(Vis& v) const=0; virtual ~Ex()=default; }; using P=std::unique_ptr<Ex>;
struct Num:Ex{ int v; explicit Num(int k):v(k){} void take(Vis& x) const override { x.on(*this); } }; struct Add:Ex{ P l,r; Add(P a,P b):l(std::move(a)),r(std::move(b)){} void take(Vis& x) const override { x.on(*this); } }; struct Mul:Ex{ P l,r; Mul(P a,P b):l(std::move(a)),r(std::move(b)){} void take(Vis& x) const override { x.on(*this); } };
struct Eval:Vis{ int out=0; int of(const Ex& e){ e.take(*this); return out; } void on(const Num& n) override { out=n.v; } void on(const Add& a) override { int l=of(*a.l),r=of(*a.r); out=l+r; } void on(const Mul& a) override { int l=of(*a.l),r=of(*a.r); out=l*r; } };
struct Show:Vis{ std::string s; void on(const Num& n) override { s+=std::to_string(n.v); } void on(const Add& a) override { s+="("; a.l->take(*this); s+="+"; a.r->take(*this); s+=")"; } void on(const Mul& a) override { a.l->take(*this); s+="*"; a.r->take(*this); } };
int main(){ P e=std::make_unique<Mul>(std::make_unique<Num>(6),std::make_unique<Add>(std::make_unique<Num>(3),std::make_unique<Num>(4))); Eval v; Show s; e->take(s); std::cout<<s.s<<"="<<v.of(*e)<<"\n"; }
