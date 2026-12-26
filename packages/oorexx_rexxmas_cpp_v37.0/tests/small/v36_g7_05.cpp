 
int main(){ for(auto s:{"a","bb"}) std::cout<<std::string_view(s).size()<<std::string(s).size(); for(std::string s:{"a","bb"}) std::cout<<s.size(); for(std::string_view s:{"a","bb"}) for(char c:s) std::cout<<c; return 0; }
