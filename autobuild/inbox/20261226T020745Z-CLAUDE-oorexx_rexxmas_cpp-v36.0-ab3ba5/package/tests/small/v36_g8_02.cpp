 
int main(){ std::string s="abc"; std::string_view v(s); s[0]='x'; for(char& c:s) c='q'; std::cout<<v<<v[1]; return 0; }
