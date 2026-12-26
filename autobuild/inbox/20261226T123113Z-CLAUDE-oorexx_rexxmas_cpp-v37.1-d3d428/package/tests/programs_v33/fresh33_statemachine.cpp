#include <iostream>
#include <map>
#include <string>
enum class S{ Idle, Run, Stop };
std::string nm(S s){ switch(s){ case S::Idle: return "idle"; case S::Run: return "run"; default: return "stop"; } }
int main(){ std::map<std::pair<int,char>,S> t; t[{0,'g'}]=S::Run; t[{1,'h'}]=S::Stop; t[{1,'p'}]=S::Idle; S s=S::Idle; for(char c:std::string("gpgh")){ auto it=t.find({(int)s,c}); if(it!=t.end()) s=it->second; std::cout<<c<<nm(s)<<" "; } std::cout<<"\n"; return 0; }
