#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(30,'a'); const char* p=s.c_str(); s.append(200,'b'); std::cout<<p[0]; }
