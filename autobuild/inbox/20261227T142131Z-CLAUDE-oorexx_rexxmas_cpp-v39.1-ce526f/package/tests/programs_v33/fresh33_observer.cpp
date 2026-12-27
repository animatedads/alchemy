#include <iostream>
#include <memory>
#include <vector>
struct Sub{ int id; Sub(int k):id(k){} void hear(int x){ std::cout<<id<<":"<<x<<" "; } ~Sub(){ std::cout<<"~"<<id<<" "; } };
struct Pub{ std::vector<std::weak_ptr<Sub>> w; void add(const std::shared_ptr<Sub>& s){ w.push_back(s); } int say(int x){ int n=0; for(auto& p:w) if(auto s=p.lock()){ s->hear(x); n++; } return n; } };
int main(){ Pub p; auto a=std::make_shared<Sub>(1); p.add(a); { auto b=std::make_shared<Sub>(2); p.add(b); std::cout<<p.say(7)<<" "<<b.use_count()<<" "; } std::cout<<p.say(8)<<" "; a.reset(); std::cout<<p.say(9)<<"\n"; return 0; }
