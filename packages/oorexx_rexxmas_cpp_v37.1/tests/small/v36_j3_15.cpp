 
int main(){ std::multimap<int,char> m{{1,'a'},{2,'b'},{1,'c'}}; auto r=m.equal_range(1); for(auto i=r.first;i!=r.second;++i) std::cout<<i->second; std::cout<<m.count(1); m.erase(1); std::cout<<m.size(); return 0; }
