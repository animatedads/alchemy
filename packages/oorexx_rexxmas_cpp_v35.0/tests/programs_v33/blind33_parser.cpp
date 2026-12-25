#include <iostream>
#include <string>
#include <cctype>
#include <stdexcept>
class P{ std::string s; size_t i=0; char peek(){ while(i<s.size()&&s[i]==' ') i++; return i<s.size()?s[i]:'\0'; } double num(){ if(peek()=='('){ i++; double v=sum(); if(peek()!=')') throw std::runtime_error("expected )"); i++; return v; } if(peek()=='-'){ i++; return -num(); } if(!std::isdigit(peek())) throw std::runtime_error(std::string("bad ")+peek()); double v=0; while(i<s.size()&&std::isdigit(s[i])) v=v*10+(s[i++]-'0'); return v; } double prod(){ double v=num(); while(peek()=='*'||peek()=='/'){ char c=s[i++]; double r=num(); if(c=='*') v*=r; else v/=r; } return v; } public: P(std::string t):s(std::move(t)){} double sum(){ double v=prod(); while(peek()=='+'||peek()=='-'){ char c=s[i++]; double r=prod(); v+=c=='+'?r:-r; } return v; } };
int main(){ for(const char* e:{"1+2*3","(1+2)*3-4/8","2*(3+4","-5+x"}){ try{ std::cout<<P(e).sum()<<" "; }catch(const std::exception& x){ std::cout<<x.what()<<"; "; } } std::cout<<"\n"; return 0; }
