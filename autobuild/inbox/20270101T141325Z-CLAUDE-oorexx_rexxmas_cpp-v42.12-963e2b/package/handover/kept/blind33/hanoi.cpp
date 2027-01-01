#include <iostream>
#include <stack>
#include <vector>
#include <array>
struct Game{ std::array<std::stack<int>,3> p; int moves=0; Game(int n){ for(int i=n;i>0;i--) p[0].push(i); } void mv(int a,int b){ p[b].push(p[a].top()); p[a].pop(); moves++; } void solve(int n,int a,int b,int c){ if(!n) return; solve(n-1,a,c,b); mv(a,c); solve(n-1,b,a,c); } };
int main(){ Game g(4); g.solve(4,0,1,2); std::cout<<g.moves<<" "<<g.p[0].size()<<g.p[2].size()<<" "<<g.p[2].top()<<"\n"; return 0; }
