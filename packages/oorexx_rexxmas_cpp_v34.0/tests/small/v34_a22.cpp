#include <cctype>
int main(){ std::string s="Hello, World"; std::cout<<s.substr(7)<<s.substr(0,4)<<s.find("o",5)<<s.compare(0,5,"Hello")<<(s>"Hello"); for(auto& c:s) c=std::toupper(c); std::cout<<s; std::string t(s.rbegin(),s.rend()); std::cout<<t; s.resize(3); s.append("!"); std::cout<<s<<s.empty()<<s.starts_with("HE"); return 0; }
