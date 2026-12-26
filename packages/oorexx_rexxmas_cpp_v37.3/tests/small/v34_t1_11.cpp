 #include <cstring>
int main(){ char* p=new char[4]; std::memcpy(p+1,"bcd",3); p[0]='a'; std::cout<<p[0]<<p[3]; std::memset(p,0,4); std::cout<<(int)p[2]; std::memmove(p,p+1,2); std::cout<<std::memcmp("ab","ab",2); delete[] p; return 0; }
