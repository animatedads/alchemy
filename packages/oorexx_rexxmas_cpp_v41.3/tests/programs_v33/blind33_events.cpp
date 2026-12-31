#include <iostream>
#include <functional>
#include <map>
#include <string>
#include <vector>
class Bus{ std::map<std::string,std::vector<std::function<void(int)>>> h; public: void on(const std::string& n,std::function<void(int)> f){ h[n].push_back(std::move(f)); } int fire(const std::string& n,int v){ auto it=h.find(n); if(it==h.end()) return 0; for(auto& f:it->second) f(v); return it->second.size(); } };
int main(){ Bus b; int sum=0; b.on("add",[&sum](int v){ sum+=v; }); b.on("add",[&](int v){ sum+=v*10; }); b.on("say",[](int v){ std::cout<<"say"<<v<<" "; }); std::cout<<b.fire("add",3)<<sum<<" "; b.fire("say",7); std::cout<<b.fire("none",1)<<"\n"; return 0; }
