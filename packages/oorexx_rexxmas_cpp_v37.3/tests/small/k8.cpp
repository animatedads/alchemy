#include <numeric>
#include <functional>
int main(){ std::vector<double> v{0.1,0.2,0.3}; double t=std::accumulate(v.begin(),v.end(),0.0); std::cout<<(t==0.6)<<(t>0.6)<<" "<<std::accumulate(v.begin(),v.end(),0)<<" "; std::sort(v.begin(),v.end(),std::greater<double>()); for(double x:v) std::cout<<x<<","; auto y=0.5f; auto z=y*2; std::cout<<sizeof(z)<<" "<<sizeof(y*2.0)<<" "<<std::max(0.1+0.2,0.3)-0.3<<"\n"; return 0; }
