#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(20,'a'); char& c=s[3]; s+=std::string(60,'x'); c='z'; std::cout<<s[3]; }
