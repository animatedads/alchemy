#include <iostream>
#include <vector>
#include <bitset>
#include <set>
int main(){ std::vector<bool> p(50,true); p[0]=p[1]=false; for(int i=2;i*i<50;i++) if(p[i]) for(int j=i*i;j<50;j+=i) p[j]=false; int c=0; for(int i=0;i<50;i++) if(p[i]){ c++; if(i>40) std::cout<<i<<" "; } std::bitset<8> b(0b1011); b.flip(0); std::cout<<c<<" "<<b<<" "<<b.count()<<" "; std::set<int> s{5,1,5,3}; s.insert(2); s.erase(5); for(int x:s) std::cout<<x; std::cout<<"\n"; return 0; }
