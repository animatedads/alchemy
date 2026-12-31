#include <iostream>
#include <map>
#include <sstream>
#include <string>
#include <vector>
#include <algorithm>
int main(){ std::istringstream in("the cat and the dog and the bird"); std::map<std::string,int> c; std::string w; while(in>>w) c[w]++; std::vector<std::pair<std::string,int>> v(c.begin(),c.end()); std::sort(v.begin(),v.end(),[](const auto& a,const auto& b){ return a.second!=b.second?a.second>b.second:a.first<b.first; }); for(const auto& p:v) std::cout<<p.first<<p.second<<" "; std::cout<<"\n"; return 0; }
