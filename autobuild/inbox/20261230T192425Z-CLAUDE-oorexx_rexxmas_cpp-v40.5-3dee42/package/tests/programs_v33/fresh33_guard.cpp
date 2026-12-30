#include <iostream>
#include <functional>
#include <stdexcept>
struct Guard{ std::function<void()> f; Guard(std::function<void()> g):f(g){} ~Guard(){ f(); } };
int work(int k){ int log=0; Guard g([&]{ std::cout<<"undo"<<log<<" "; }); log=k; if(k>2) throw std::runtime_error("too big"); log++; return log; }
int main(){ for(int i=1;i<5;i++){ try{ std::cout<<work(i)<<" "; }catch(const std::exception& e){ std::cout<<e.what()<<" "; } } std::cout<<"\n"; return 0; }
