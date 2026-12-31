#include <iostream>
#include <string>
#include <string_view>
std::string_view f(){ std::string s = "a long enough string for the heap"; return s; }
int main(){ auto v = f(); std::cout << v; }
