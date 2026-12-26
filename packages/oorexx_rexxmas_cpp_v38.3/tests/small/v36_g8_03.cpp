 
int main(){ std::string s="abcdef"; auto v=std::string_view(s).substr(1,3); s[2]='Z'; std::cout<<v; return 0; }
