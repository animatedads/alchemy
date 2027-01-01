#include <iostream>
#include <array>
#include <string_view>
#include <map>
#include <functional>
enum class St{Idle,Run,Stop,Count}; enum class Ev{Go,Halt,Reset,Count};
constexpr std::array<std::string_view,3> names{"Idle","Run","Stop"};
class Machine{
  St s=St::Idle; std::map<std::pair<St,Ev>,std::function<St()>> t; int runs{};
public:
  Machine(){ t[{St::Idle,Ev::Go}]=[this]{++runs;return St::Run;}; t[{St::Run,Ev::Halt}]=[]{return St::Stop;}; t[{St::Stop,Ev::Reset}]=[this]{return runs<2?St::Idle:St::Stop;}; }
  bool fire(Ev e){ auto it=t.find({s,e}); if(it==t.end()) return false; s=it->second(); return true; }
  std::string_view name()const{ return names[static_cast<size_t>(s)]; }
};
int main(){ Machine m; for(Ev e:{Ev::Halt,Ev::Go,Ev::Halt,Ev::Reset,Ev::Go,Ev::Halt,Ev::Reset}){ bool ok=m.fire(e); std::cout<<(ok?"+":"-")<<m.name()<<" "; } std::cout<<"\n"; static_assert(names.size()==static_cast<size_t>(St::Count)); }
