 
int main(){ std::vector<std::string_view> v{"a","b"}; v.emplace_back("c"); v.push_back(std::string_view("dd",1)); for(auto x:v) std::cout<<x<<x.size(); std::map<std::string_view,int> m{{"k",1}}; std::cout<<m["k"]<<m.at("k"); return 0; }
