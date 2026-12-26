#include <iostream>
#include <array>
#include <memory>
#include <string>
#include <vector>
class Trie{
  struct Node{ std::array<std::unique_ptr<Node>,26> kid; bool end=false; int through=0; };
  Node root;
  static void walk(const Node& n,std::string& at,std::vector<std::string>& out){ if(n.end) out.push_back(at); for(int i=0;i<26;++i) if(n.kid[i]){ at.push_back(static_cast<char>('a'+i)); walk(*n.kid[i],at,out); at.pop_back(); } }
public:
  void insert(const std::string& w){ Node* n=&root; for(char c:w){ auto& k=n->kid[c-'a']; if(!k) k=std::make_unique<Node>(); n=k.get(); ++n->through; } n->end=true; }
  std::vector<std::string> with(const std::string& p)const{ const Node* n=&root; for(char c:p){ n=n->kid[c-'a'].get(); if(!n) return {}; } std::string at=p; std::vector<std::string> out; walk(*n,at,out); return out; }
};
int main(){ Trie t; for(auto w:{"rexx","rex","regina","oorexx","ooze"}) t.insert(w); for(auto p:{"re","oo","x"}){ std::cout<<p<<":"; for(const auto& w:t.with(p)) std::cout<<" "<<w; std::cout<<"\n"; } }
