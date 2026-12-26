#include <iostream>
#include <vector>
#include <string>
#include <map>
#include <memory>
#include <algorithm>
#include <functional>
struct Iv{ int a,b; bool operator<(const Iv& o) const { return a<o.a||(a==o.a&&b<o.b); } };
std::vector<Iv> merge(std::vector<Iv> v){ std::sort(v.begin(),v.end()); std::vector<Iv> r; for(const Iv& i:v){ if(!r.empty()&&i.a<=r.back().b) r.back().b=std::max(r.back().b,i.b); else r.push_back(i); } return r; }
int main(){ for(auto [a,b]:merge({{8,10},{1,3},{2,6},{15,18},{17,20},{6,7}})) std::cout<<"["<<a<<","<<b<<"]"; int gaps=0; auto m=merge({{1,2},{4,5},{9,9}}); for(size_t i=1;i<m.size();i++) gaps+=m[i].a-m[i-1].b-1; std::cout<<gaps<<"\n"; }
