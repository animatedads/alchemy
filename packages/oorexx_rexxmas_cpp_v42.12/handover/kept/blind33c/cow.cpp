#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
class Text{ std::shared_ptr<std::string> p; void own(){ if(p.use_count()>1) p=std::make_shared<std::string>(*p); } public: Text(const char* s):p(std::make_shared<std::string>(s)){} char operator[](size_t i) const { return (*p)[i]; } void set(size_t i,char c){ own(); (*p)[i]=c; } bool shares(const Text& o) const { return p==o.p; } const std::string& str() const { return *p; } long users() const { return p.use_count(); } };
int main(){ Text a("hello"),b=a,c=b; std::cout<<a.users()<<a.shares(c); b.set(0,'j'); std::cout<<a.users()<<a.shares(b)<<b.str()<<a.str()<<b[1]; c=b; std::cout<<a.users()<<b.users()<<"\n"; }
