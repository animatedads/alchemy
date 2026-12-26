 
int main(){ std::string s="abc"; std::string_view v=s; s[0]='x'; std::cout<<v; return 0; }
