 struct PH{size_t operator()(const std::pair<int,int>& p)const{return std::hash<int>()(p.first)*31+std::hash<int>()(p.second);}};
int main(){ std::unordered_set<std::pair<int,int>,PH> s; s.insert({1,2}); s.insert({2,1}); s.emplace(1,2); for(auto& p:s) std::cout<<p.first<<p.second<<" "; std::cout<<s.count({2,1}); return 0; }
