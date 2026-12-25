#include <numeric>
#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <iomanip>
#include <cmath>
std::vector<int> primes(int n){ std::vector<bool> c(n+1,false); std::vector<int> p; for(int i=2;i<=n;i++){ if(c[i]) continue; p.push_back(i); for(long j=(long)i*i;j<=n;j+=i) c[j]=true; } return p; }
int main(){ auto p=primes(60); std::cout<<p.size()<<" "<<p.back()<<" "; double s=0; for(int x:p) s+=1.0/x; std::cout<<std::fixed<<std::setprecision(5)<<s<<" "<<std::sqrt(p[5])<<std::defaultfloat<<" "<<std::accumulate(p.begin(),p.end(),0L)<<"\n"; unsigned h=2166136261u; for(char c:std::string("rexx")){ h^=(unsigned char)c; h*=16777619u; } std::cout<<h<<" "<<std::hex<<h<<std::dec<<" "<<__builtin_popcount(h)<<"\n"; }
