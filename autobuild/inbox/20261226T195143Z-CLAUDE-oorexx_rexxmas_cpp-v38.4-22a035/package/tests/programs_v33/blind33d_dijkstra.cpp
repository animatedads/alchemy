#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <queue>
#include <climits>
struct Edge{ int to,w; };
class Graph{ std::vector<std::vector<Edge>> g; public: explicit Graph(int n):g(n){} void link(int a,int b,int w){ g[a].push_back({b,w}); g[b].push_back({a,w}); } std::vector<int> from(int s) const { std::vector<int> d(g.size(),INT_MAX); std::priority_queue<std::pair<int,int>,std::vector<std::pair<int,int>>,std::greater<std::pair<int,int>>> q; d[s]=0; q.push({0,s}); while(!q.empty()){ auto [c,u]=q.top(); q.pop(); if(c>d[u]) continue; for(const auto& e:g[u]) if(c+e.w<d[e.to]){ d[e.to]=c+e.w; q.push({d[e.to],e.to}); } } return d; } };
int main(){ Graph g(6); g.link(0,1,7); g.link(0,2,9); g.link(0,5,14); g.link(1,2,10); g.link(1,3,15); g.link(2,3,11); g.link(2,5,2); g.link(3,4,6); g.link(4,5,9); for(int d:g.from(0)) std::cout<<d<<" "; std::cout<<"\n"; }
