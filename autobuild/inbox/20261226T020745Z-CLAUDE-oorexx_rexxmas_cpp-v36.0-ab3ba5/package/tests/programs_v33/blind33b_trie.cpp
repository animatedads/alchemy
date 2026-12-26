#include <iostream>
#include <map>
#include <memory>
#include <string>
#include <vector>
class Trie{ struct N{ std::map<char,std::unique_ptr<N>> k; bool end=false; }; N root; static void walk(const N& n,std::string& s,std::vector<std::string>& o){ if(n.end) o.push_back(s); for(const auto& p:n.k){ s.push_back(p.first); walk(*p.second,s,o); s.pop_back(); } } public: void add(const std::string& w){ N* n=&root; for(char c:w){ auto& p=n->k[c]; if(!p) p=std::make_unique<N>(); n=p.get(); } n->end=true; } std::vector<std::string> with(const std::string& pre) const { const N* n=&root; for(char c:pre){ auto it=n->k.find(c); if(it==n->k.end()) return {}; n=it->second.get(); } std::vector<std::string> o; std::string s=pre; walk(*n,s,o); return o; } };
int main(){ Trie t; for(const char* w:{"car","cart","care","dog","cat"}) t.add(w); for(auto& w:t.with("car")) std::cout<<w<<" "; std::cout<<t.with("x").size()<<t.with("").size()<<"\n"; return 0; }
