#include <iostream>
#include <string>
#include <vector>
std::vector<std::string> split(const std::string& s,char d){ std::vector<std::string> r; std::string cur; for(char c:s){ if(c==d){ r.push_back(cur); cur.clear(); } else cur+=c; } r.push_back(std::move(cur)); return r; }
std::string join(const std::vector<std::string>& v,const std::string& sep){ std::string r; for(size_t i=0;i<v.size();i++){ if(i) r+=sep; r+=v[i]; } return r; }
bool pal(std::string s){ std::string t(s.rbegin(),s.rend()); return s==t; }
int main(){ auto v=split("ab,c,,def",','); std::cout<<v.size()<<" "<<join(v,"-")<<" "<<pal("level")<<pal("ab")<<" "; std::string s="hello world"; s.replace(0,5,"HELLO"); s.insert(5,","); std::cout<<s<<" "<<s.find("wor")<<" "<<s.substr(7)<<" "<<(s.find("zz")==std::string::npos)<<"\n"; return 0; }
