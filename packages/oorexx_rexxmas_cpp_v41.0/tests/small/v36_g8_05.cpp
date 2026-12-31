 
int main(){ char b[]="abc"; std::string_view v=b; b[1]='X'; std::cout<<v; return 0; }
