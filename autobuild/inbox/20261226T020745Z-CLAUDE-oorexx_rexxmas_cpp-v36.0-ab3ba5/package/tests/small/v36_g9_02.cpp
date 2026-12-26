 
int main(){ std::string s="key=val"; std::string_view v=s; auto k=v.substr(0,v.find('=')); auto x=v.substr(v.find('=')+1); std::cout<<k<<x; s[0]='K'; std::cout<<k; std::string c(k); c+="!"; std::cout<<c<<s; return 0; }
