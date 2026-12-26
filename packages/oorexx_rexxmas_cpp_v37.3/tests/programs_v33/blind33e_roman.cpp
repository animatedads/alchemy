#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
std::string roman(int n){ static const std::pair<int,const char*> t[]={{1000,"M"},{900,"CM"},{500,"D"},{400,"CD"},{100,"C"},{90,"XC"},{50,"L"},{40,"XL"},{10,"X"},{9,"IX"},{5,"V"},{4,"IV"},{1,"I"}}; std::string r; for(auto& [v,s]:t) while(n>=v){ r+=s; n-=v; } return r; }
int back(const std::string& s){ std::map<char,int> m{{'I',1},{'V',5},{'X',10},{'L',50},{'C',100},{'D',500},{'M',1000}}; int t=0; for(size_t i=0;i<s.size();++i){ int a=m[s[i]],b=i+1<s.size()?m[s[i+1]]:0; t+=a<b?-a:a; } return t; }
int main(){ for(int n:{4,9,1994,2026,3999}) std::cout<<roman(n)<<"="<<back(roman(n))<<" "; std::cout<<"\n"; }
