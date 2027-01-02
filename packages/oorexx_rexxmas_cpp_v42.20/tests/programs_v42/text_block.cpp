#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ const char* p; { std::string s(40,'z'); p=s.data(); } std::cout<<p[0]; }
