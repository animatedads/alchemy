#include <iostream>
#include <sstream>
#include <string>
#include <vector>
std::vector<std::string> wrap(const std::string& t,size_t w){ std::istringstream in(t); std::string word,line; std::vector<std::string> out; while(in>>word){ if(!line.empty()&&line.size()+1+word.size()>w){ out.push_back(line); line=""; } if(!line.empty()) line+=' '; line+=word; } if(!line.empty()) out.push_back(line); return out; }
int main(){ for(const auto& l:wrap("the quick brown fox jumps over the lazy dog again and again",16)) std::cout<<"|"<<l<<std::string(16-l.size(),'.')<<"|\n"; std::ostringstream o; o<<1<<','<<2.5<<','<<"x"; std::cout<<o.str()<<o.str().size()<<"\n"; return 0; }
