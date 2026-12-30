int main(){ std::string s="abc"; const char* p=s.c_str(); std::cout<<p[1]<<strlen(p)<<(p+1); return 0; }
