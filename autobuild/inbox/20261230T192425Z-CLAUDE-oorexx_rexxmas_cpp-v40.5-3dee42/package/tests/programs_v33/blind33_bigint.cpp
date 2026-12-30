#include <iostream>
#include <string>
#include <algorithm>
class Big{ std::string d; public: Big(std::string s):d(s){ std::reverse(d.begin(),d.end()); } Big operator+(const Big& o) const { std::string r; int c=0; for(size_t i=0;i<std::max(d.size(),o.d.size())||c;i++){ int s=c+(i<d.size()?d[i]-'0':0)+(i<o.d.size()?o.d[i]-'0':0); r+=char('0'+s%10); c=s/10; } std::reverse(r.begin(),r.end()); return Big(r); } std::string str() const { return std::string(d.rbegin(),d.rend()); } };
int main(){ Big a("0"),b("1"); for(int i=0;i<100;i++){ Big c=a+b; a=b; b=c; } std::cout<<a.str()<<"\n"; return 0; }
