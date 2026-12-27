#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <numeric>
#include <stdexcept>
class Rat{ long n,d; public: Rat(long a=0,long b=1):n(a),d(b){ if(!b) throw std::invalid_argument("zero denominator"); long g=std::gcd(a,b); if(g){ n/=g; d/=g; } if(d<0){ n=-n; d=-d; } } friend Rat operator+(Rat a,const Rat& b){ return Rat(a.n*b.d+b.n*a.d,a.d*b.d); } friend Rat operator*(const Rat& a,const Rat& b){ return {a.n*b.n,a.d*b.d}; } friend bool operator<(const Rat& a,const Rat& b){ return a.n*b.d<b.n*a.d; } Rat operator-() const { return Rat(-n,d); } explicit operator double() const { return double(n)/d; } friend std::ostream& operator<<(std::ostream& o,const Rat& r){ o<<r.n; if(r.d!=1) o<<"/"<<r.d; return o; } };
int main(){ Rat h(1,2),t(1,3); std::cout<<h+t<<" "<<h*t<<" "<<-h<<" "<<Rat(4,-6)<<" "<<h+1<<" "<<(t<h)<<" "<<double(h+t)<<" "; std::vector<Rat> v{h,t,Rat(3,4),2}; std::sort(v.begin(),v.end()); for(auto& r:v) std::cout<<r<<","; Rat s; for(int i=1;i<=6;i++) s=s+Rat(1,i); std::cout<<" "<<s<<" "; try{ Rat(1,0); }catch(std::invalid_argument& e){ std::cout<<e.what(); } std::cout<<"\n"; }
