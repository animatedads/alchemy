#include <iostream>
#include <sstream>
#include <vector>
#include <string>
#include <optional>
#include <charconv>
#include <string_view>
std::vector<std::string> split(const std::string& s,char sep){ std::vector<std::string> r; std::string cur; bool q=false; for(size_t i=0;i<s.size();++i){ char c=s[i]; if(q){ if(c=='"'){ if(i+1<s.size()&&s[i+1]=='"'){cur+='"';++i;} else q=false; } else cur+=c; } else if(c=='"') q=true; else if(c==sep){ r.push_back(std::move(cur)); cur.clear(); } else cur+=c; } r.push_back(cur); return r; }
std::optional<int> number(std::string_view s){ int v{}; auto [p,ec]=std::from_chars(s.data(),s.data()+s.size(),v); if(ec!=std::errc{}||p!=s.data()+s.size()) return std::nullopt; return v; }
int main(){ std::istringstream in("id,name,score\n1,\"Dyer, T\",40\n2,\"say \"\"hi\"\"\",x\n3,,-7\n"); std::string line; std::getline(in,line); auto head=split(line,','); int sum=0; while(std::getline(in,line)){ auto f=split(line,','); std::cout<<head[1]<<"=["<<f[1]<<"] "; if(auto n=number(f[2])){ sum+=*n; std::cout<<*n; } else std::cout<<"bad "<<f[2]; std::cout<<"\n"; } std::cout<<sum<<"\n"; }
