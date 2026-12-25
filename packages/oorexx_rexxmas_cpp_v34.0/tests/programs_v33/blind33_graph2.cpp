#include <iostream>
#include <queue>
#include <vector>
#include <climits>
struct Edge{ int to,w; };
int main(){ int n=5; std::vector<std::vector<Edge>> g(n); auto add=[&](int a,int b,int w){ g[a].push_back({b,w}); g[b].push_back({a,w}); }; add(0,1,4); add(0,2,1); add(2,1,2); add(1,3,5); std::vector<int> d(n,INT_MAX); std::priority_queue<std::pair<int,int>,std::vector<std::pair<int,int>>,std::greater<>> q; d[0]=0; q.push({0,0}); while(!q.empty()){ auto [c,u]=q.top(); q.pop(); if(c>d[u]) continue; for(const Edge& e:g[u]) if(c+e.w<d[e.to]){ d[e.to]=c+e.w; q.push({d[e.to],e.to}); } } for(int x:d) std::cout<<(x==INT_MAX?-1:x)<<" "; std::cout<<"\n"; return 0; }
