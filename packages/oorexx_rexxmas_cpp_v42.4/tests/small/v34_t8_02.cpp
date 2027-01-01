 const char* g(const char* p){return p?p:"(gone)";}
int main(){ std::cout<<g(nullptr); char b[]="hey"; std::cout<<g(b); return 0; }
