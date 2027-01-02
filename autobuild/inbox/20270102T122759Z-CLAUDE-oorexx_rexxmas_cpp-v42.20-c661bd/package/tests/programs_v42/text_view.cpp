#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(20,'a'); std::string_view v=s; s+=std::string(50,'c'); std::cout<<v[0]; }
