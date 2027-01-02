#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(20,'a'); const char* p=s.c_str(); { std::string t=std::move(s); } std::cout<<p[0]; }
