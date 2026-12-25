#include <iostream>
#include <vector>
#include <string>
using Grid=std::vector<std::string>;
int near(const Grid& g,int r,int c){ int n=0; for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){ if(!i&&!j) continue; int y=r+i,x=c+j; if(y>=0&&y<(int)g.size()&&x>=0&&x<(int)g[y].size()&&g[y][x]=='#') n++; } return n; }
Grid step(const Grid& g){ Grid r=g; for(size_t i=0;i<g.size();i++) for(size_t j=0;j<g[i].size();j++){ int n=near(g,i,j); r[i][j]=(n==3||(n==2&&g[i][j]=='#'))?'#':'.'; } return r; }
int main(){ Grid g={".....","..#..","..#..","..#..","....."}; for(int k=0;k<3;k++) g=step(g); for(auto& l:g) std::cout<<l<<"\n"; return 0; }
