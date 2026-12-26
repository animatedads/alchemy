 
int main(){ std::string s="a,b,c"; std::string_view r=s; auto n=std::min(r.find(','),r.size()); std::cout<<r<<n; return 0; }
