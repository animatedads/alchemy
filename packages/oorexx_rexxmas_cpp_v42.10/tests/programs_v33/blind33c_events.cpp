#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
class Bus{ std::map<std::string,std::vector<std::function<void(int)>>> h; public: void on(const std::string& e,std::function<void(int)> f){ h[e].push_back(std::move(f)); } int fire(const std::string& e,int v){ auto it=h.find(e); if(it==h.end()) return 0; for(auto& f:it->second) f(v); return (int)it->second.size(); } };
struct Meter{ int total=0; void hit(int v){ total+=v; } };
int main(){ Bus b; Meter m; int last=0; b.on("a",[&m](int v){ m.hit(v); }); b.on("a",[&](int v){ last=v; }); b.on("b",[k=10](int v) mutable { k+=v; std::cout<<k<<" "; }); std::cout<<b.fire("a",3)<<b.fire("a",4)<<b.fire("z",1)<<" "; b.fire("b",1); b.fire("b",1); std::cout<<m.total<<last<<"\n"; }
