#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
template<typename K,typename V> class Tree{ struct Node{ K k; V v; std::unique_ptr<Node> l,r; Node(K a,V b):k(std::move(a)),v(std::move(b)){} }; std::unique_ptr<Node> root; size_t n=0; template<typename F> static void visit(const std::unique_ptr<Node>& p,F f){ if(!p) return; visit(p->l,f); f(p->k,p->v); visit(p->r,f); } static int depth(const Node* p){ return p?1+std::max(depth(p->l.get()),depth(p->r.get())):0; } public: bool put(K k,V v){ auto* at=&root; while(*at){ if(k<(*at)->k) at=&(*at)->l; else if((*at)->k<k) at=&(*at)->r; else{ (*at)->v=std::move(v); return false; } } *at=std::make_unique<Node>(std::move(k),std::move(v)); ++n; return true; } const V* get(const K& k) const { const Node* p=root.get(); while(p){ if(k<p->k) p=p->l.get(); else if(p->k<k) p=p->r.get(); else return &p->v; } return nullptr; } template<typename F> void each(F f) const { visit(root,f); } size_t size() const { return n; } int depth() const { return depth(root.get()); } };
int main(){ Tree<std::string,int> t; for(auto p:std::vector<std::pair<std::string,int>>{{"m",1},{"c",2},{"x",3},{"a",4},{"d",5},{"m",9}}) std::cout<<t.put(p.first,p.second); std::cout<<" "<<t.size()<<t.depth()<<" "; t.each([](const std::string& k,int v){ std::cout<<k<<v<<" "; }); std::cout<<(t.get("d")?*t.get("d"):-1)<<(t.get("q")==nullptr)<<"\n"; }
