#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <sstream>
std::string enc(const std::string& s){ std::string o; for(size_t i=0;i<s.size();){ size_t j=i; while(j<s.size()&&s[j]==s[i]) ++j; o+=std::to_string(j-i)+s[i]; i=j; } return o; }
std::string dec(const std::string& s){ std::istringstream in(s); int n; char c; std::string o; while(in>>n>>c) o.append(n,c); return o; }
int main(){ std::string s="aaabccdddd",e=enc(s); std::cout<<e<<" "<<dec(e)<<" "<<(dec(e)==s)<<"\n"; }
