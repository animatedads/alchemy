 
int main(){ for(std::string_view s="a-b"; auto c:s) std::cout<<c<<'.'; std::string_view s="hello"; std::cout<<s.starts_with("he")<<s.ends_with('o')<<s.front()<<s.back()<<s[1]<<s.at(2)<<std::string(s.begin(),s.end())<<std::count(s.begin(),s.end(),'l')<<*std::max_element(s.begin(),s.end())<<s.rfind('l')<<s.find("lo"); return 0; }
