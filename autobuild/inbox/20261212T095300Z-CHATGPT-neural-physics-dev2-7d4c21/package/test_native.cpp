// No external runtime dependency. Exact fixtures for zero weights and output biases.
#include <cassert>
#include <cmath>
#include <cstdint>
#include <limits>
#include <vector>
#include <iostream>
extern "C" int nedo_propose_v2(int,int,const int32_t*,const int32_t*,const uint8_t*,const float*,const float*,const float*,const float*,int,const float*,float*,float*) noexcept;
int main(){
 constexpr int P=113574;std::vector<float>w(P);int32_t row[]={0,1,2},nbr[]={1,0};uint8_t pins[]={1,0};float grad[]={1,2,3,4,5,6},prev[]={0,0,0,1,2,3},accepted[]={0,0,0,.1f,.2f,.3f},log[]={-9,-9,-9},out[6],next[3];int checks=0;
 auto run=[&](){return nedo_propose_v2(2,2,row,nbr,pins,grad,prev,accepted,w.data(),P,log,out,next);};
 assert(run()==0);for(float x:out)assert(x==0);for(float x:next)assert(x==-10);++checks;
 // Last direction bias precedes the 96x96 + 96 + 3x96 + 3 scale head.
 w[P-(96*96+96+3*96+3)-3]=1;assert(run()==0);assert(out[0]==0&&out[1]==0&&out[2]==0);assert(std::abs(out[3]-std::exp(-10.f)*std::tanh(1.f))<1e-9f);assert(out[4]==0&&out[5]==0);++checks;
 pins[1]=1;assert(run()==0);for(float x:out)assert(x==0);++checks;pins[1]=0;
 log[0]=-20;assert(run()==0&&next[0]==-20);++checks;log[0]=-9;
 for(int k=0;k<4;++k){for(float& x:out)x=123;for(float& x:next)x=123;
 if(k==0)pins[0]=2;
 if(k==1)row[1]=3;
 if(k==2)grad[0]=std::numeric_limits<float>::quiet_NaN();
 if(k==3)log[0]=1000;
 assert(run()!=0);for(float x:out)assert(x==123);for(float x:next)assert(x==123);++checks;
 pins[0]=1;row[1]=1;grad[0]=1;log[0]=-9;
 }
 std::cout<<checks<<" native checks PASS\n";
}
