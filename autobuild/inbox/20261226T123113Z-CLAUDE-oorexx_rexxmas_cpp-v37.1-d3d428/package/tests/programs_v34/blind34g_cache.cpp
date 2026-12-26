#include <iostream>
#include <list>
#include <unordered_map>
#include <optional>
#include <string>
template<typename K,typename V> class Lru{
  size_t cap; std::list<std::pair<K,V>> l; std::unordered_map<K,typename std::list<std::pair<K,V>>::iterator> m; int hits=0;
public:
  explicit Lru(size_t c):cap(c){}
  std::optional<V> get(const K& k){ auto it=m.find(k); if(it==m.end()) return std::nullopt; ++hits; l.splice(l.begin(),l,it->second); return it->second->second; }
  void put(const K& k,V v){ if(auto it=m.find(k);it!=m.end()){ it->second->second=std::move(v); l.splice(l.begin(),l,it->second); return; }
    if(l.size()==cap){ m.erase(l.back().first); l.pop_back(); } l.emplace_front(k,std::move(v)); m[k]=l.begin(); }
  void show()const{ for(auto& [k,v]:l) std::cout<<k<<"="<<v<<" "; std::cout<<"hits "<<hits<<"\n"; }
};
int main(){ Lru<int,std::string> c(2); c.put(1,"one"); c.put(2,"two"); std::cout<<c.get(1).value_or("-")<<"\n"; c.put(3,"three"); std::cout<<c.get(2).value_or("-")<<"\n"; c.put(1,"uno"); c.show(); }
