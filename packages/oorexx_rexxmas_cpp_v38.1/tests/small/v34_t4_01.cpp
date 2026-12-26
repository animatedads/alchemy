int main(){ std::string s="abc"; char* p=s.data(); p[0]='X'; std::cout<<s; return 0; }
