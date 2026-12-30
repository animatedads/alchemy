 
int main(){ std::string s="a,b,c"; std::string_view r=s; std::vector<std::string_view> p; p.push_back(r.substr(0,1)); std::cout<<p[0]; return 0; }
