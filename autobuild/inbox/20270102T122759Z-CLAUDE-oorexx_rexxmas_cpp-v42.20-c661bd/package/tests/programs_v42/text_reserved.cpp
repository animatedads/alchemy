#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(20,'a'); const char* p=s.data(); s.reserve(300); std::cout<<*p; }
