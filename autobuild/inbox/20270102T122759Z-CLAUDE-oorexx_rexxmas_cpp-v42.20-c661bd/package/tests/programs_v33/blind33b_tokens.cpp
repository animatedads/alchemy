#include <iostream>
#include <string>
#include <variant>
#include <vector>
struct Tok{ enum Kind{ Num, Op, End } kind; int v; char op; };
class Lex{ const std::string& s; size_t i=0; public: Lex(const std::string& t):s(t){} Tok next(){ while(i<s.size()&&s[i]==' ') ++i; if(i>=s.size()) return {Tok::End,0,0}; if(s[i]>='0'&&s[i]<='9'){ int v=0; while(i<s.size()&&s[i]>='0'&&s[i]<='9') v=v*10+s[i++]-'0'; return {Tok::Num,v,0}; } return {Tok::Op,0,s[i++]}; } };
int main(){ std::string t="12 + 7*3"; Lex l(t); std::vector<Tok> v; for(Tok k=l.next();k.kind!=Tok::End;k=l.next()) v.push_back(k); int sum=0; for(const Tok& k:v){ if(k.kind==Tok::Num) sum+=k.v; else std::cout<<k.op; } std::cout<<v.size()<<" "<<sum<<"\n"; return 0; }
