#include <iostream>
#include <string>
#include <vector>
#include <algorithm>
#include <numeric>
void rec(std::string s,size_t k,std::vector<std::string>& o){ if(k==s.size()){ o.push_back(s); return; } for(size_t i=k;i<s.size();i++){ std::swap(s[k],s[i]); rec(s,k+1,o); } }
long choose(int n,int k){ std::vector<long> r(k+1,0); r[0]=1; for(int i=1;i<=n;i++) for(int j=std::min(i,k);j>0;j--) r[j]+=r[j-1]; return r[k]; }
int main(){ std::vector<std::string> o; rec("abc",0,o); std::sort(o.begin(),o.end()); for(auto& x:o) std::cout<<x<<" "; std::string p="abc"; int n=0; do n++; while(std::next_permutation(p.begin(),p.end())); std::cout<<n<<p<<" "<<choose(30,15)<<" "; std::vector<int> v(5); std::iota(v.begin(),v.end(),1); std::rotate(v.begin(),v.begin()+2,v.end()); for(int x:v) std::cout<<x; std::cout<<"\n"; return 0; }
