#include <cstring>
int main(){ std::cout<<"a\x41\101\\\"q\t|"<<(int)'\x7f'<<(int)'\r'<<(int)'\0'<<'\''<<"x" "y"<<std::string("a\0b",3).size(); std::string s="abc"; const char* p=s.c_str(); std::cout<<p[1]<<*(p+2)<<strlen(p)<<s.data(); return 0; }
