#include <iostream>
#include <numeric>
class Rat{ long n,d; void norm(){ long g=std::gcd(n,d); if(g){ n/=g; d/=g; } if(d<0){ n=-n; d=-d; } } public: Rat(long a=0,long b=1):n(a),d(b){ norm(); } friend Rat operator+(const Rat& a,const Rat& b){ return Rat(a.n*b.d+b.n*a.d,a.d*b.d); } friend Rat operator*(const Rat& a,const Rat& b){ return Rat(a.n*b.n,a.d*b.d); } friend bool operator==(const Rat& a,const Rat& b){ return a.n==b.n&&a.d==b.d; } friend std::ostream& operator<<(std::ostream& o,const Rat& r){ o<<r.n; if(r.d!=1) o<<"/"<<r.d; return o; } };
int main(){ Rat s; for(int i=1;i<=4;i++) s=s+Rat(1,i); std::cout<<s<<" "<<Rat(2,4)*Rat(-2,3)<<" "<<(Rat(1,2)==Rat(3,6))<<" "<<Rat(4,2)+1<<"\n"; return 0; }
