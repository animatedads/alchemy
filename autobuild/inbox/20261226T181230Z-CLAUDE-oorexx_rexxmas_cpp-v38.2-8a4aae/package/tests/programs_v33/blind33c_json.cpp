#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <sstream>
#include <variant>
struct Json{ enum class T{ Null,Num,Str,Arr,Obj } t=T::Null; double n=0; std::string s; std::vector<Json> a; std::vector<std::pair<std::string,Json>> o; static Json num(double d){ Json j; j.t=T::Num; j.n=d; return j; } static Json str(std::string x){ Json j; j.t=T::Str; j.s=std::move(x); return j; } std::string dump() const { switch(t){ case T::Null: return "null"; case T::Num:{ std::ostringstream q; q<<n; return q.str(); } case T::Str: return "\""+s+"\""; case T::Arr:{ std::string r="["; for(size_t i=0;i<a.size();++i){ if(i) r+=","; r+=a[i].dump(); } return r+"]"; } case T::Obj:{ std::string r="{"; bool first=true; for(const auto& [k,v]:o){ if(!first) r+=","; first=false; r+="\""+k+"\":"+v.dump(); } return r+"}"; } } return ""; } };
int main(){ Json j; j.t=Json::T::Obj; j.o.push_back({"x",Json::num(1.5)}); Json l; l.t=Json::T::Arr; l.a={Json::num(1),Json::str("hi"),Json()}; j.o.emplace_back("l",l); std::cout<<j.dump()<<"\n"; }
