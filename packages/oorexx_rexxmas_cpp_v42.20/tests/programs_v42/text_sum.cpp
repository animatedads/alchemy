#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string a="ab"; const char* p=(a+"some more text, for the heap").c_str(); std::cout<<p[0]; }
