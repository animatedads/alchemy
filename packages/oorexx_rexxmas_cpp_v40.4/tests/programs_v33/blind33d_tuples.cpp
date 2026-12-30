#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <tuple>
#include <optional>
std::tuple<int,std::string,double> row(int k){ return {k,"r"+std::to_string(k),k/2.0}; }
std::optional<int> parse(const std::string& s){ if(s.empty()) return std::nullopt; int v=0; for(char c:s){ if(c<'0'||c>'9') return {}; v=v*10+(c-'0'); } return v; }
int main(){ auto [a,b,c]=row(3); std::cout<<a<<b<<c<<" "; auto t=row(5); std::get<0>(t)+=1; std::cout<<std::get<0>(t)<<std::get<1>(t).size()<<" "; int x; double z; std::tie(x,std::ignore,z)=row(9); std::cout<<x<<z<<" "; for(auto s:{"12","x",""}){ auto r=parse(s); std::cout<<(r?*r:-1)<<r.has_value()<<r.value_or(7)<<","; } std::cout<<(std::make_tuple(1,2)<std::make_tuple(1,3))<<"\n"; }
