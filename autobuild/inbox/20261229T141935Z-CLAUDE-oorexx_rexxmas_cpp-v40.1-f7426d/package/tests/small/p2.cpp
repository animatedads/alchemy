#include <cstring>
#include <cctype>
int main(){ const char* s="hello"; char b[8]="hey"; std::cout<<strlen(s)<<std::strlen(b)<<(strcmp(s,b)<0)<<(std::strcmp(b,"hey")==0)<<atoi("42x")<<(isspace(32)!=0)<<(std::isupper(65)!=0)<<(std::isalnum(95)!=0)<<" "; std::cout<<std::min({3,1,2})<<std::max({3,1,2})<<std::min(2.5,1.5)<<std::max(std::string("a"),std::string("b"))<<std::clamp(9,1,5)<<" "; int a[]={4,2,9}; std::sort(a,a+3); std::cout<<a[0]<<a[2]<<*std::max_element(a,a+3)<<std::accumulate(a,a+3,0)<<std::count(a,a+3,9); return 0; }
