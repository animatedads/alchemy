#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <sstream>
#include <cctype>
int main(){ std::string t="The cat. The dog; the END, a cat!"; std::map<std::string,int> f; std::string w; for(char c:t+" "){ if(std::isalpha((unsigned char)c)) w+=std::tolower(c); else if(!w.empty()){ ++f[w]; w.clear(); } } std::vector<std::pair<std::string,int>> v(f.begin(),f.end()); std::stable_sort(v.begin(),v.end(),[](auto& a,auto& b){ return a.second>b.second; }); for(auto& [k,n]:v) std::cout<<k<<":"<<n<<" "; std::cout<<f.size()<<"\n"; }
