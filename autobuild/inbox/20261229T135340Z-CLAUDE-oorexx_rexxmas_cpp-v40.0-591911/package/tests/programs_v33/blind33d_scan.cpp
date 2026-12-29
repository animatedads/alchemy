#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <cctype>
#include <stdexcept>
struct Calc{ const char* p; explicit Calc(const char* s):p(s){} char look(){ while(*p==' ') ++p; return *p; } double num(){ look(); double v=0; while(std::isdigit(*p)) v=v*10+(*p++-'0'); if(*p=='.'){ ++p; double k=0.1; while(std::isdigit(*p)){ v+=(*p++-'0')*k; k/=10; } } return v; } double prim(){ if(look()=='('){ ++p; double v=sum(); if(look()!=')') throw std::runtime_error("expected )"); ++p; return v; } if(look()=='-'){ ++p; return -prim(); } return num(); } double prod(){ double v=prim(); for(;;){ char c=look(); if(c=='*'){ ++p; v*=prim(); } else if(c=='/'){ ++p; double d=prim(); if(d==0) throw std::runtime_error("division by zero"); v/=d; } else return v; } } double sum(){ double v=prod(); for(;;){ char c=look(); if(c=='+'){ ++p; v+=prod(); } else if(c=='-'){ ++p; v-=prod(); } else return v; } } };
int main(){ for(const char* s:{"1+2*3","(1+2)*-3.5","2/ (5-5)","8/3","(1"}){ try{ std::cout<<Calc(s).sum()<<" "; }catch(const std::exception& e){ std::cout<<"!"<<e.what()<<" "; } } std::cout<<"\n"; }
