#include <iostream>
#include <string>
#include <algorithm>
#include <vector>
class Big{
  std::vector<int> d; void trim(){ while(d.size()>1&&d.back()==0) d.pop_back(); }
public:
  Big(unsigned long long v=0){ do{ d.push_back(static_cast<int>(v%10)); v/=10; }while(v); }
  friend Big operator+(const Big& a,const Big& b){ Big r; r.d.clear(); int c=0; for(size_t i=0;i<std::max(a.d.size(),b.d.size())||c;++i){ int s=c+(i<a.d.size()?a.d[i]:0)+(i<b.d.size()?b.d[i]:0); r.d.push_back(s%10); c=s/10; } return r; }
  Big& operator*=(const Big& o){ std::vector<int> r(d.size()+o.d.size(),0); for(size_t i=0;i<d.size();++i){ int c=0; for(size_t j=0;j<o.d.size()||c;++j){ long long cur=r[i+j]+c+(j<o.d.size()?1LL*d[i]*o.d[j]:0); r[i+j]=static_cast<int>(cur%10); c=static_cast<int>(cur/10);} } d.swap(r); trim(); return *this; }
  bool operator<(const Big& o)const{ if(d.size()!=o.d.size()) return d.size()<o.d.size(); return std::lexicographical_compare(d.rbegin(),d.rend(),o.d.rbegin(),o.d.rend()); }
  explicit operator std::string()const{ std::string s; for(auto it=d.rbegin();it!=d.rend();++it) s+=static_cast<char>('0'+*it); return s; }
};
std::ostream& operator<<(std::ostream& o,const Big& b){ return o<<static_cast<std::string>(b); }
int main(){ Big f=1; for(int i=2;i<=25;++i) f*=i; std::cout<<f<<"\n"; Big a,b=1; for(int i=0;i<100;++i){ Big t=a+b; a=b; b=t; } std::cout<<a<<" "<<(a<f)<<(f<a)<<"\n"; }
