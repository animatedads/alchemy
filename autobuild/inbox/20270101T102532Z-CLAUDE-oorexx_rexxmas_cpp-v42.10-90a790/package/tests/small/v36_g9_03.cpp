 
int main(){ std::vector<std::string_view> p; std::string s="a,b,c"; std::string_view r=s; while(!r.empty()){ auto n=std::min(r.find(','),r.size()); p.push_back(r.substr(0,n)); r.remove_prefix(std::min(n+1,r.size())); } for(auto t:p) std::cout<<t<<';'; std::cout<<p.size(); return 0; }
