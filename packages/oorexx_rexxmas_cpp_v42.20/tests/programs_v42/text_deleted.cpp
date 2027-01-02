#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string* s=new std::string(20,'a'); const char* p=s->c_str(); delete s; std::cout<<p[0]; }
