#include <iostream>
#include <string>
#include <vector>
#include <algorithm>
#include <numeric>
#include <iomanip>
struct Item{ std::string name; int qty; double price; };
bool operator<(const Item& a,const Item& b){ return a.name<b.name; }
class Inventory{
  std::vector<Item> items;
public:
  Inventory& add(const std::string& n,int q,double p){ auto it=std::find_if(items.begin(),items.end(),[&n](const Item& i){return i.name==n;}); if(it!=items.end()){it->qty+=q;it->price=p;} else items.push_back({n,q,p}); return *this; }
  double total()const{ return std::accumulate(items.begin(),items.end(),0.0,[](double s,const Item& i){return s+i.qty*i.price;}); }
  void report(std::ostream& os){ std::sort(items.begin(),items.end()); os<<std::left<<std::setw(10)<<"name"<<std::right<<std::setw(5)<<"qty"<<std::setw(9)<<"price"<<'\n'; for(const auto& i:items) os<<std::left<<std::setw(10)<<i.name<<std::right<<std::setw(5)<<i.qty<<std::setw(9)<<std::fixed<<std::setprecision(2)<<i.price<<'\n'; }
};
int main(){ Inventory v; v.add("nail",100,0.05).add("hammer",2,12.5).add("nail",50,0.06); v.report(std::cout); std::cout<<"total "<<v.total()<<'\n'; }
