#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
#include <array>
using M=std::array<std::array<unsigned long long,2>,2>;
constexpr unsigned long long MOD=1000000007ULL;
M mul(const M& a,const M& b){ M r{}; for(int i=0;i<2;i++) for(int j=0;j<2;j++) for(int k=0;k<2;k++) r[i][j]=(r[i][j]+a[i][k]*b[k][j])%MOD; return r; }
unsigned long long fib(unsigned long long n){ M r{{{1,0},{0,1}}},b{{{1,1},{1,0}}}; while(n){ if(n&1) r=mul(r,b); b=mul(b,b); n>>=1; } return r[0][1]; }
int main(){ std::cout<<fib(10)<<" "<<fib(90)<<" "<<fib(1000000)<<"\n"; }
