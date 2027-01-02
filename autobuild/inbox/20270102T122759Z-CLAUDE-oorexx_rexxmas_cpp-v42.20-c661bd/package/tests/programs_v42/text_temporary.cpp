#include <iostream>
#include <string>
#include <string_view>
#include <utility>
std::string f(){ return "a text that is long enough to be on the heap"; }
int main(){ const char* p=f().c_str(); std::cout<<p; }
