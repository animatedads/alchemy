#include <iostream>
#include <map>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>
#include <variant>
#include <vector>
namespace json {
struct Value; using Array=std::vector<Value>; using Object=std::map<std::string,Value>;
struct Value { std::variant<std::nullptr_t,bool,double,std::string,std::shared_ptr<Array>,std::shared_ptr<Object>> v; };
class Parser { std::string_view s; size_t i=0;
  void ws(){ while(i<s.size()&&std::isspace((unsigned char)s[i])) ++i; }
  [[noreturn]] void fail(const char* m){ throw std::runtime_error(std::string(m)+" at "+std::to_string(i)); }
  char peek(){ ws(); if(i>=s.size()) fail("unexpected end"); return s[i]; }
  void want(char c){ if(peek()!=c) fail("unexpected character"); ++i; }
public: explicit Parser(std::string_view t):s(t){}
  Value parse(){ Value r=value(); ws(); if(i!=s.size()) fail("trailing text"); return r; }
  Value value(){ switch(char c=peek()){ case '{': return object(); case '[': return array(); case '"': return Value{string()}; case 't': lit("true"); return Value{true}; case 'f': lit("false"); return Value{false}; case 'n': lit("null"); return Value{nullptr}; default: if(c=='-'||std::isdigit((unsigned char)c)) return number(); fail("bad value"); } }
  void lit(std::string_view w){ if(s.substr(i,w.size())!=w) fail("bad literal"); i+=w.size(); }
  Value number(){ size_t b=i; while(i<s.size()&&(std::isdigit((unsigned char)s[i])||s[i]=='-'||s[i]=='+'||s[i]=='.'||s[i]=='e')) ++i; return Value{std::stod(std::string(s.substr(b,i-b)))}; }
  std::string string(){ want('"'); std::string r; while(true){ if(i>=s.size()) fail("open string"); char c=s[i++]; if(c=='"') return r; if(c=='\\'){ c=s[i++]; switch(c){ case 'n': r+='\n'; break; case 't': r+='\t'; break; default: r+=c; } } else r+=c; } }
  Value array(){ auto a=std::make_shared<Array>(); want('['); if(peek()==']'){++i; return Value{a};} do a->push_back(value()); while(peek()==','&&++i); want(']'); return Value{a}; }
  Value object(){ auto o=std::make_shared<Object>(); want('{'); if(peek()=='}'){++i; return Value{o};} do{ ws(); std::string k=string(); want(':'); (*o)[std::move(k)]=value(); }while(peek()==','&&++i); want('}'); return Value{o}; }
};
void print(std::ostream& o,const Value& v,int d=0){ std::string pad(d*2,' ');
  std::visit([&](const auto& x){ using T=std::decay_t<decltype(x)>;
    if constexpr(std::is_same_v<T,std::nullptr_t>) o<<"null"; else if constexpr(std::is_same_v<T,bool>) o<<(x?"true":"false"); else if constexpr(std::is_same_v<T,double>) o<<x; else if constexpr(std::is_same_v<T,std::string>) o<<'"'<<x<<'"';
    else if constexpr(std::is_same_v<T,std::shared_ptr<Array>>){ o<<"["; bool f=true; for(auto& e:*x){ if(!f) o<<","; f=false; print(o,e,d+1);} o<<"]"; }
    else { o<<"{\n"; size_t n=0; for(auto& [k,e]:*x){ o<<pad<<"  \""<<k<<"\": "; print(o,e,d+1); if(++n<x->size()) o<<","; o<<"\n"; } o<<pad<<"}"; } },v.v); }
}
int main(){ for(const char* t:{R"({"b":[1,2.5,-3e2,{"x":null}],"a":"q\"z","t":true})","[1,2","{\"a\" 1}","[]  x","nul","\"abc"}){ try{ json::print(std::cout,json::Parser(t).parse()); std::cout<<"\n"; }catch(const std::exception& e){ std::cout<<"error: "<<e.what()<<"\n"; } } }
