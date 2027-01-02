#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s="abc"; const char* p=s.c_str(); s="a much longer text that needs new storage here"; std::cout<<p; }
