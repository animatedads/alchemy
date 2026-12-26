#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>
class Trace{ std::string s; static int depth; public: explicit Trace(std::string x):s(std::move(x)){ std::cout<<std::string(depth*2,' ')<<">"<<s<<"\n"; ++depth; } ~Trace(){ --depth; std::cout<<std::string(depth*2,' ')<<"<"<<s<<(std::uncaught_exceptions()?" (unwinding)":"")<<"\n"; } Trace(const Trace&)=delete; Trace& operator=(const Trace&)=delete; };
int Trace::depth=0;
struct ParseError:std::runtime_error{ int line; ParseError(const std::string& m,int l):std::runtime_error(m),line(l){} };
int parse(const std::vector<std::string>& v,size_t i){ Trace t("parse "+std::to_string(i)); if(i==v.size()) return 0; if(v[i].empty()) throw ParseError("empty",(int)i+1); return (int)v[i].size()+parse(v,i+1); }
int main(){ std::cout<<parse({"ab","c"},0)<<"\n"; try{ Trace t("try"); parse({"x","","y"},0); }catch(const ParseError& e){ std::cout<<e.what()<<" line "<<e.line<<"\n"; }catch(...){ std::cout<<"other\n"; } }
