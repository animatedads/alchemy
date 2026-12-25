#include <iostream>
#include <memory>
struct Tree{ struct N{ int k; std::unique_ptr<N> l,r; N(int x):k(x){} }; std::unique_ptr<N> root; int n=0; bool add(int k){ std::unique_ptr<N>* p=&root; while(*p){ if(k==(*p)->k) return false; p=k<(*p)->k?&(*p)->l:&(*p)->r; } *p=std::make_unique<N>(k); n++; return true; } void walk(const std::unique_ptr<N>& t) const { if(!t) return; walk(t->l); std::cout<<t->k<<" "; walk(t->r); } int depth(const N* t) const { if(!t) return 0; int a=depth(t->l.get()),b=depth(t->r.get()); return 1+(a>b?a:b); } };
int main(){ Tree t; for(int k:{5,2,8,1,9,2,7}) std::cout<<t.add(k); std::cout<<" "; t.walk(t.root); std::cout<<t.n<<" "<<t.depth(t.root.get())<<"\n"; return 0; }
