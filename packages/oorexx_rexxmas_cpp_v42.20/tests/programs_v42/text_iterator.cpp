#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(20,'a'); auto it=s.begin()+2; s.append(40,'b'); std::cout<<*it; }
