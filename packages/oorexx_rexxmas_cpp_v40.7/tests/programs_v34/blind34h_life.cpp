#include <iostream>
#include <vector>
#include <set>
#include <utility>
#include <map>
using Cell=std::pair<int,int>; using World=std::set<Cell>;
World step(const World& w){ std::map<Cell,int> n; for(const auto& [r,c]:w) for(int dr=-1;dr<=1;++dr) for(int dc=-1;dc<=1;++dc) if(dr||dc) ++n[{r+dr,c+dc}]; World out; for(const auto& [cell,k]:n) if(k==3||(k==2&&w.count(cell))) out.insert(cell); return out; }
void draw(const World& w,int h,int wd){ for(int r=0;r<h;++r){ for(int c=0;c<wd;++c) std::cout<<(w.contains({r,c})?'#':'.'); std::cout<<'\n'; } }
int main(){ World g{{0,1},{1,2},{2,0},{2,1},{2,2}}; for(int i=0;i<4;++i) g=step(g); draw(g,4,4); std::cout<<g.size()<<' '<<(g==World{{1,2},{2,3},{3,1},{3,2},{3,3}})<<'\n'; }
