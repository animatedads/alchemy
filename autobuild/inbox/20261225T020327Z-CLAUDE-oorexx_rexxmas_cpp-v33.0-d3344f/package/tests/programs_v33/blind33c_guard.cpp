#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <stdexcept>
struct Log{ std::string& o; std::string n; Log(std::string& s,std::string k):o(s),n(std::move(k)){ o+="+"+n; } ~Log(){ o+="-"+n; } };
int run(std::string& o,int k){ Log a(o,"a"); try{ Log b(o,"b"); if(k==1) throw std::runtime_error("one"); if(k==2) throw 7; Log c(o,"c"); return 0; }catch(const std::runtime_error& e){ o+=e.what(); return 1; } }
int main(){ for(int k=0;k<3;k++){ std::string o; int r=-1; try{ r=run(o,k); }catch(int x){ o+="!"+std::to_string(x); } std::cout<<r<<o<<"\n"; } }
