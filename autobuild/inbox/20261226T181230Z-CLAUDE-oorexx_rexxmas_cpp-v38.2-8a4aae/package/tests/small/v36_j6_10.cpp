 
int main(){ std::set<std::string,std::greater<>> s{"a","c","b"}; for(auto& x:s) std::cout<<x; std::cout<<*s.begin()<<s.count("b")<<s.contains("z")<<*s.lower_bound("b"); auto [it,ok]=s.insert("c"); std::cout<<*it<<ok; s.erase("a"); std::cout<<s.size(); std::set<int> t{1,2,3}; std::cout<<(t.find(4)==t.end())<<*t.rbegin(); return 0; }
