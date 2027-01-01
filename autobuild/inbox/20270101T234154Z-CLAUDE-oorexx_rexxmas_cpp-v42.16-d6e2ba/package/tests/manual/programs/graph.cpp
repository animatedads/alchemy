#include <algorithm>
#include <functional>
#include <iostream>
#include <limits>
#include <queue>
#include <set>
#include <string>
#include <unordered_map>
#include <vector>
template<class W> class Graph { struct Edge{ std::string to; W w; }; std::unordered_map<std::string,std::vector<Edge>> adj;
public: Graph& edge(const std::string& a,const std::string& b,W w){ adj[a].push_back({b,w}); adj[b].push_back({a,w}); return *this; }
 std::pair<W,std::vector<std::string>> path(const std::string& s,const std::string& t) const { std::unordered_map<std::string,W> dist; std::unordered_map<std::string,std::string> prev; using Q=std::pair<W,std::string>; std::priority_queue<Q,std::vector<Q>,std::greater<Q>> q; dist[s]=W{}; q.emplace(W{},s);
  while(!q.empty()){ auto [d,u]=q.top(); q.pop(); if(d>dist.at(u)) continue; if(u==t) break; auto it=adj.find(u); if(it==adj.end()) continue; for(const auto& [v,w]:it->second){ W nd=d+w; if(auto f=dist.find(v);f==dist.end()||nd<f->second){ dist[v]=nd; prev[v]=u; q.emplace(nd,v); } } }
  if(!dist.count(t)) return {std::numeric_limits<W>::max(),{}}; std::vector<std::string> p{t}; while(p.back()!=s) p.push_back(prev.at(p.back())); std::reverse(p.begin(),p.end()); return {dist.at(t),p}; }
 std::set<std::string> reach(const std::string& s) const { std::set<std::string> seen; std::function<void(const std::string&)> go=[&](const std::string& u){ if(!seen.insert(u).second) return; if(auto it=adj.find(u);it!=adj.end()) for(auto& e:it->second) go(e.to); }; go(s); return seen; } };
struct DSU{ std::vector<int> p,r; explicit DSU(int n):p(n),r(n,0){ for(int i=0;i<n;++i) p[i]=i; } int find(int x){ return p[x]==x?x:p[x]=find(p[x]); } bool join(int a,int b){ a=find(a); b=find(b); if(a==b) return false; if(r[a]<r[b]) std::swap(a,b); p[b]=a; if(r[a]==r[b]) ++r[a]; return true; } };
int main(){ Graph<int> g; g.edge("A","B",4).edge("A","C",2).edge("C","B",1).edge("B","D",5).edge("X","Y",1); auto [d,p]=g.path("A","D"); std::cout<<d; for(auto& s:p) std::cout<<' '<<s; auto [e,q]=g.path("A","X"); std::cout<<' '<<(e==std::numeric_limits<int>::max())<<q.size()<<'\n'; for(auto& s:g.reach("B")) std::cout<<s; 
 struct E{int a,b,w;}; std::vector<E> es{{0,1,7},{1,2,3},{0,2,1},{2,3,2},{1,3,9}}; std::sort(es.begin(),es.end(),[](const E& x,const E& y){return x.w<y.w;}); DSU u(4); int sum=0; for(auto [a,b,w]:es) if(u.join(a,b)) sum+=w; std::cout<<' '<<sum<<'\n'; }
