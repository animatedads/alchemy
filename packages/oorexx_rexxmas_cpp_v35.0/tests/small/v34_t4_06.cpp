int main(){ std::string s="abc"; std::memcpy(&s[1],"XY",2); std::cout<<s; std::memcpy(s.data(),"PQ",2); std::cout<<s; return 0; }
