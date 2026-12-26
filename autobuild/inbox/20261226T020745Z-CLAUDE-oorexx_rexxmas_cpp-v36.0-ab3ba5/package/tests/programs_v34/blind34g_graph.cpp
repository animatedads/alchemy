#include <iostream>
#include <vector>
#include <queue>
#include <limits>
#include <unordered_map>
#include <string>
#include <algorithm>
struct Edge{int to;int w;};
class Graph{
  std::vector<std::vector<Edge>> adj; std::unordered_map<std::string,int> id; std::vector<std::string> name;
  int node(const std::string& s){ auto [it,fresh]=id.try_emplace(s,(int)name.size()); if(fresh){name.push_back(s);adj.emplace_back();} return it->second; }
public:
  Graph& edge(const std::string& a,const std::string& b,int w){ int x=node(a),y=node(b); adj[x].push_back({y,w}); adj[y].push_back({x,w}); return *this; }
  std::pair<int,std::string> path(const std::string& a,const std::string& b){
    constexpr int inf=std::numeric_limits<int>::max(); std::vector<int> d(adj.size(),inf),p(adj.size(),-1);
    using P=std::pair<int,int>; std::priority_queue<P,std::vector<P>,std::greater<P>> q; int s=id.at(a); d[s]=0; q.push({0,s});
    while(!q.empty()){ auto [c,u]=q.top(); q.pop(); if(c>d[u]) continue; for(auto [v,w]:adj[u]) if(c+w<d[v]){ d[v]=c+w; p[v]=u; q.emplace(d[v],v);} }
    std::vector<std::string> r; for(int v=id.at(b);v!=-1;v=p[v]) r.push_back(name[v]); std::reverse(r.begin(),r.end());
    std::string t; for(auto& x:r){ if(!t.empty()) t+='>'; t+=x; } return {d[id.at(b)],t};
  }
};
int main(){ Graph g; g.edge("A","B",4).edge("A","C",1).edge("C","B",2).edge("B","D",5).edge("C","D",9); auto [c,t]=g.path("A","D"); std::cout<<c<<" "<<t<<"\n"; }
