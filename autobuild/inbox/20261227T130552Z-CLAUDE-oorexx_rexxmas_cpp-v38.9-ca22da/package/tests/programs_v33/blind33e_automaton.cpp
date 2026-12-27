#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <set>
struct Nfa{ std::map<int,std::map<char,std::set<int>>> d; std::set<int> f; bool run(const std::string& s) const { std::set<int> cur{0}; for(char c:s){ std::set<int> nx; for(int q:cur){ auto i=d.find(q); if(i==d.end()) continue; auto j=i->second.find(c); if(j!=i->second.end()) nx.insert(j->second.begin(),j->second.end()); } cur=nx; if(cur.empty()) return false; } for(int q:cur) if(f.count(q)) return true; return false; } };
int main(){ Nfa n; n.d[0]['a']={0,1}; n.d[0]['b']={0}; n.d[1]['b']={2}; n.f={2}; for(auto s:{"ab","aab","ba","","abab"}) std::cout<<n.run(s); std::cout<<"\n"; }
