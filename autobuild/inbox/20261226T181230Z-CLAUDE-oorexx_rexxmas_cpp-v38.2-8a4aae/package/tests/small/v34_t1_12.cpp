 #include <cstring>
int main(){ const char* s="hey"; char* p=new char[std::strlen(s)+1]; std::memcpy(p,s,4); std::cout<<p; delete[] p; return 0; }
