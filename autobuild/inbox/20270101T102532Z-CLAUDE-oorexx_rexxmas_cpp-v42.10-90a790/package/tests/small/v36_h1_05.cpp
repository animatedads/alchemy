 
int main(){ std::vector<std::string_view> p; std::string s="a,b,c"; std::string_view r=s; p.push_back(r.substr(0,1)); std::cout<<p[0]; p.push_back(r.substr(2,1)); std::cout<<p[0]<<p[1]; return 0; }
