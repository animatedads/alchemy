int main(){ std::string s="abc"; char* p=&s[0]; p[0]='X'; *(p+1)='Y'; std::cout<<s; return 0; }
