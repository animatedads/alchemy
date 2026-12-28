 
int main(){ std::vector<std::string_view> p; std::string s="a,b,c"; std::string_view r=s; p.push_back(r.substr(0,1)); for(auto t:p) std::cout<<t; return 0; }
