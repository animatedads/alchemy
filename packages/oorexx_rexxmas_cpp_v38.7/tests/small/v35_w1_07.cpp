 struct N{ int w=7; };
int main(){ std::map<int,std::string> m; m.try_emplace(3); m.try_emplace(4,"x"); auto [it,ok]=m.try_emplace(4,"y"); std::cout<<m.size()<<m[4]<<ok; std::map<std::string,std::vector<int>> v; v.try_emplace("a").first->second.push_back(1); std::cout<<v["a"].size(); std::unordered_map<int,N> u; u.try_emplace(1); std::cout<<u.at(1).w; return 0; }
