 
int main(){ std::map<std::string,int,std::less<>> m{{"a",1}}; std::string_view k="a"; std::cout<<m.count(k)<<m.find(k)->second; std::unordered_set<std::string_view> u{"a","b","a"}; std::cout<<u.size()<<u.count("b"); return 0; }
