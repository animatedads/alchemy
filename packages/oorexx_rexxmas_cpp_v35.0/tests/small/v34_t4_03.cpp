int main(){ std::string s="abc"; char& c=s[1]; c='X'; std::cout<<s; char* q=&c; *q='Z'; std::cout<<s; return 0; }
