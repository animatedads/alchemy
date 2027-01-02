#include <iostream>
#include <string>
#include <string_view>
#include <utility>

int main(){ std::string s(3,'a'); const char* p=s.c_str(); s+="bc"; std::cout<<p[4]<<p; s[0]='z'; std::cout<<*p; s="qq"; std::cout<<p; s.reserve(100); p=s.data(); s.append(60,'x'); std::cout<<p[30]<<(p==s.data()); std::string a(20,'x'),b(30,'y'); const char* q=a.data(); std::swap(a,b); std::cout<<*q<<(q==b.data()); std::string t=std::move(b); std::cout<<*q<<(q==t.data()); }
