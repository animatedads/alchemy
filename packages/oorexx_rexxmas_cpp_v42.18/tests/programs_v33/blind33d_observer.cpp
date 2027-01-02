#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
class Subject; struct Watcher{ virtual void told(Subject& s,int v)=0; virtual ~Watcher(){} };
class Subject{ std::vector<Watcher*> w; int v=0; public: void add(Watcher* x){ w.push_back(x); } void drop(Watcher* x){ w.erase(std::remove(w.begin(),w.end(),x),w.end()); } void set(int k){ if(k==v) return; v=k; for(auto* x:w) x->told(*this,v); } int get() const { return v; } size_t n() const { return w.size(); } };
struct Printer:Watcher{ std::string p; explicit Printer(std::string s):p(std::move(s)){} void told(Subject&,int v) override { std::cout<<p<<v<<" "; } };
struct Capper:Watcher{ int top; explicit Capper(int t):top(t){} void told(Subject& s,int v) override { if(v>top) s.set(top); } };
int main(){ Subject s; Printer a("a"),b("b"); Capper c(10); s.add(&a); s.add(&c); s.add(&b); s.set(5); s.set(50); std::cout<<s.get()<<" "; s.drop(&a); s.set(7); std::cout<<s.n()<<"\n"; }
