#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <sstream>
std::vector<std::string> split(const std::string& s,char d){ std::vector<std::string> v; std::stringstream in(s); std::string p; while(std::getline(in,p,d)) v.push_back(p); return v; }
std::string trim(const std::string& s){ auto a=s.find_first_not_of(" \t"); if(a==std::string::npos) return ""; auto b=s.find_last_not_of(" \t"); return s.substr(a,b-a+1); }
std::string join(const std::vector<std::string>& v,const std::string& d){ std::string r; for(auto it=v.begin();it!=v.end();++it){ if(it!=v.begin()) r+=d; r+=*it; } return r; }
bool pal(const std::string& s){ return std::equal(s.begin(),s.begin()+s.size()/2,s.rbegin()); }
int main(){ auto v=split(" a, bc ,,d ",','); for(auto& x:v) x=trim(x); std::cout<<v.size()<<join(v,"|")<<" "<<pal("racecar")<<pal("ab")<<" "; std::string t="one two two"; size_t p=0; while((p=t.find("two",p))!=std::string::npos){ t.replace(p,3,"2"); p+=1; } std::cout<<t<<" "<<t.rfind('2')<<(t.compare("one")>0)<<(t<"onf")<<"\n"; }
