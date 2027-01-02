#include <iostream>
#include <map>
#include <string>
#include <vector>
#include <algorithm>
#include <iomanip>
struct Item{ std::string sku; int qty; double price; };
class Store{ std::map<std::string,Item> m; public: Store& add(const Item& i){ auto it=m.find(i.sku); if(it==m.end()) m[i.sku]=i; else it->second.qty+=i.qty; return *this; } bool take(const std::string& s,int n){ auto it=m.find(s); if(it==m.end()||it->second.qty<n) return false; it->second.qty-=n; if(!it->second.qty) m.erase(it); return true; } double value() const { double v=0; for(const auto& [k,i]:m) v+=i.qty*i.price; return v; } std::vector<Item> byValue() const { std::vector<Item> v; for(auto& p:m) v.push_back(p.second); std::sort(v.begin(),v.end(),[](const Item& a,const Item& b){ return a.qty*a.price>b.qty*b.price; }); return v; } };
int main(){ Store s; s.add({"nut",100,0.05}).add({"bolt",50,0.2}).add({"nut",20,0.05}).add({"gear",2,12.5}); std::cout<<s.take("bolt",10)<<s.take("cog",1)<<s.take("gear",3)<<" "<<std::fixed<<std::setprecision(2)<<s.value()<<"\n"; for(auto& i:s.byValue()) std::cout<<std::left<<std::setw(6)<<i.sku<<std::right<<std::setw(4)<<i.qty<<"\n"; std::cout<<s.take("gear",2)<<s.byValue().size()<<"\n"; return 0; }
