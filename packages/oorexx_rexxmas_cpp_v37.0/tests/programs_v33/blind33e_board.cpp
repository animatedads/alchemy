#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <array>
class Ttt{ std::array<char,9> b; public: Ttt(){ b.fill('.'); } char win() const { static const int L[8][3]={{0,1,2},{3,4,5},{6,7,8},{0,3,6},{1,4,7},{2,5,8},{0,4,8},{2,4,6}}; for(auto& l:L) if(b[l[0]]!='.'&&b[l[0]]==b[l[1]]&&b[l[1]]==b[l[2]]) return b[l[0]]; return 0; } bool full() const { return std::count(b.begin(),b.end(),'.')==0; } int best(char me,char at,int& seen){ ++seen; if(char w=win()) return w==me?1:-1; if(full()) return 0; int v=at==me?-2:2; for(auto& c:b) if(c=='.'){ c=at; int s=best(me,at=='X'?'O':'X',seen); c='.'; v=at==me?std::max(v,s):std::min(v,s); } return v; } void put(int i,char c){ b[i]=c; } };
int main(){ Ttt t; t.put(0,'X'); t.put(4,'O'); t.put(8,'X'); t.put(1,'O'); t.put(7,'X'); int n=0; int v=t.best('O','O',n); std::cout<<v<<" "<<n<<"\n"; }
