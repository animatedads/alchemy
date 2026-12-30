int main(){ std::string s="abc"; char b[4]; std::memcpy(b,s.data(),4); std::cout<<b; std::memcpy(b,&s[1],2); std::cout<<b; return 0; }
