#include <iostream>
#include <list>
#include <unordered_map>
class Lru{ int cap; std::list<std::pair<int,int>> l; std::unordered_map<int,std::list<std::pair<int,int>>::iterator> m; public: Lru(int c):cap(c){} int get(int k){ auto it=m.find(k); if(it==m.end()) return -1; l.splice(l.begin(),l,it->second); return it->second->second; } void put(int k,int v){ auto it=m.find(k); if(it!=m.end()){ it->second->second=v; l.splice(l.begin(),l,it->second); return; } if((int)l.size()==cap){ m.erase(l.back().first); l.pop_back(); } l.push_front({k,v}); m[k]=l.begin(); } };
int main(){ Lru c(2); c.put(1,10); c.put(2,20); std::cout<<c.get(1)<<" "; c.put(3,30); std::cout<<c.get(2)<<" "<<c.get(3)<<" "<<c.get(1)<<"\n"; return 0; }
