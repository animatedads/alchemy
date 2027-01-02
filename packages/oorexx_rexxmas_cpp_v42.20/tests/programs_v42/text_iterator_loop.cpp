#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(20,'a'); for(auto it=s.begin(); it!=s.end(); ++it) if(it==s.begin()) s+=std::string(99,'b'); std::cout<<s.size(); }
