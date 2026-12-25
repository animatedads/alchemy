#include <iostream>
#include <string>
class Sql{ std::string s; bool w=false; public: Sql(const std::string& t):s("select * from "+t){ std::cout<<"+"; } Sql(const Sql& o):s(o.s),w(o.w){ std::cout<<"c"; } ~Sql(){ std::cout<<"-"; } Sql& where(const std::string& c){ s+=(w?" and ":" where ")+c; w=true; return *this; } Sql limit(int n) const { Sql r(*this); r.s+=" limit "+std::to_string(n); return r; } const std::string& str() const { return s; } };
int main(){ std::cout<<Sql("t").where("a=1").where("b=2").limit(3).str()<<"\n"; Sql q("u"); std::cout<<q.where("x").str().size()<<"\n"; Sql z=q.limit(1); std::cout<<z.str()<<"\n"; return 0; }
