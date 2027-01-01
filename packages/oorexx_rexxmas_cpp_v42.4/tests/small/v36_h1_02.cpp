 
int main(){ std::string s="a,b,c"; std::string_view r=s; r.remove_prefix(2); std::cout<<r; return 0; }
