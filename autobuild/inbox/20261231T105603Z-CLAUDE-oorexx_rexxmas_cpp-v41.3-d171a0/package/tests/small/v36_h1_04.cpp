 
int main(){ std::string s="a,b,c"; std::string_view r=s; while(!r.empty()) { std::cout<<r; r.remove_prefix(1); } return 0; }
