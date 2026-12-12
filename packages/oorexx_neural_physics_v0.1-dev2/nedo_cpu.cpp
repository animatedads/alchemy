// Architecture: Tom Dyer. Implementation: ChatGPT GPT-6.2.
// Independent CPU forward-pass implementation from NeDO network.py, pinned in README.
// No state mutation, collision handling or physics integration. FP32 only.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>
#include <limits>
#include <exception>
namespace {
constexpr int W=96, P=113574;
using V=std::vector<float>;
V linear(const V& x,int n,int in,int out,const float*& p){
 const float* w=p; const float* b=p+in*out; p=b+out;
 V y(size_t(n)*out);
 for(int i=0;i<n;++i)for(int j=0;j<out;++j){float s=b[j];for(int k=0;k<in;++k)s+=x[size_t(i)*in+k]*w[j*in+k];y[size_t(i)*out+j]=s;}
 return y;
}
V norm(const V& x,int n,const float*& p){
 const float* w=p;const float* b=p+W;p=b+W;V y(x.size());
 for(int i=0;i<n;++i){double m=0,v=0;for(int j=0;j<W;++j)m+=x[size_t(i)*W+j];m/=W;for(int j=0;j<W;++j){double d=x[size_t(i)*W+j]-m;v+=d*d;}float inv=1/std::sqrt(v/W+1e-5);for(int j=0;j<W;++j)y[size_t(i)*W+j]=(x[size_t(i)*W+j]-m)*inv*w[j]+b[j];}
 return y;
}
void add(V& a,const V& b){for(size_t i=0;i<a.size();++i)a[i]+=b[i];}
void silu(V& x){for(auto& a:x)a=a/(1+std::exp(-a));}
void gelu(V& x){for(auto& a:x)a=0.5f*a*(1+std::erf(a/std::sqrt(2.f)));}
bool finite(const float* x,size_t n){for(size_t i=0;i<n;++i)if(!std::isfinite(x[i]))return false;return true;}
}
// Weights: PyTorch state_dict registration order, row-major linear weights then bias.
// One graph; input features already normalized; CSR incoming edges, duplicate edges retained.
// Outputs are raw proposed direction and next log scales, NOT accepted physical displacements.
extern "C" int nedo_forward_v1(int n,int edges,const int32_t* row,const int32_t* nbr,const float* features,const float* weights,int count,const float* log_scale,float* direction,float* next_log) noexcept {
 if(n<=0||edges<0||!row||(!nbr&&edges)||!features||!weights||!log_scale||!direction||!next_log||count!=P)return 1;
 if(row[0]!=0||row[n]!=edges)return 2;
 for(int i=0;i<n;++i)if(row[i]<0||row[i]>row[i+1]||row[i+1]>edges)return 2;
 for(int i=0;i<edges;++i)if(nbr[i]<0||nbr[i]>=n)return 2;
 if(!finite(features,size_t(n)*9)||!finite(weights,P)||!finite(log_scale,3))return 3;
 try{
 const float* p=weights;V x(features,features+size_t(n)*9);x=linear(x,n,9,W,p);silu(x);x=linear(x,n,W,W,p);
 V z=norm(x,n,p),mean(z.size(),0);for(int i=0;i<n;++i){int d=row[i+1]-row[i];if(!d)continue;for(int e=row[i];e<row[i+1];++e)for(int j=0;j<W;++j)mean[size_t(i)*W+j]+=z[size_t(nbr[e])*W+j];for(int j=0;j<W;++j)mean[size_t(i)*W+j]/=d;}
 add(x,linear(mean,n,W,W,p));z=norm(x,n,p);z=linear(z,n,W,4*W,p);gelu(z);add(x,linear(z,n,4*W,W,p));z=norm(x,n,p);
 V dir=linear(z,n,W,W,p);silu(dir);dir=linear(dir,n,W,3,p);for(auto& a:dir)a=std::tanh(a);
 V pooled(W,0);for(int i=0;i<n;++i)for(int j=0;j<W;++j)pooled[j]+=z[size_t(i)*W+j]/n;
 V s=linear(pooled,1,W,W,p);silu(s);s=linear(s,1,W,3,p);for(int j=0;j<3;++j)s[j]=std::max(-20.f,log_scale[j]+2*std::tanh(s[j]/2)-1);
 if(p!=weights+P||!finite(dir.data(),dir.size())||!finite(s.data(),3))return 3;
 std::copy(dir.begin(),dir.end(),direction);std::copy(s.begin(),s.end(),next_log);return 0;
 }catch(const std::exception&){return 4;}
}

// Network feature preparation and proposal only. Accepted displacement is supplied
// by the physics owner on the next call; this function never mutates history.
extern "C" int nedo_propose_v2(int n,int edges,const int32_t* row,const int32_t* nbr,const uint8_t* pinned,const float* gradient,const float* previous_gradient,const float* accepted_update,const float* weights,int count,const float* log_scale,float* proposal,float* next_log) noexcept {
 if(n<=0||!pinned||!gradient||!previous_gradient||!accepted_update||!log_scale||!proposal||!next_log)return 1;
 const size_t size=size_t(n)*3;
 if(!finite(gradient,size)||!finite(previous_gradient,size)||!finite(accepted_update,size)||!finite(log_scale,3))return 3;
 try {
  const double tiny=std::numeric_limits<float>::min(); double peak=0,ss=0;size_t free_count=0;
  for(int i=0;i<n;++i){if(pinned[i]>1)return 1;if(!pinned[i]){++free_count;for(int j=0;j<3;++j)peak=std::max(peak,std::abs(double(gradient[size_t(i)*3+j])));}}
  if(peak>0)for(int i=0;i<n;++i)if(!pinned[i])for(int j=0;j<3;++j){double a=gradient[size_t(i)*3+j]/peak;ss+=a*a;}
  double rms=std::max(tiny,peak*std::sqrt(std::max(tiny,ss/std::max(size_t(1),free_count*3))));
  double scale[3];for(int j=0;j<3;++j){scale[j]=std::max(tiny,double(std::exp(log_scale[j])));if(!std::isfinite(scale[j]))return 3;}
  V features(size_t(n)*9,0),direction(size),output(size);float logs[3];
  for(int i=0;i<n;++i)if(!pinned[i])for(int j=0;j<3;++j){size_t k=size_t(i)*3+j,b=size_t(i)*9+j;features[b]=10*std::tanh(gradient[k]/rms/10);features[b+3]=10*std::tanh(previous_gradient[k]/rms/10);features[b+6]=10*std::tanh(accepted_update[k]/scale[j]/10);}
  int rc=nedo_forward_v1(n,edges,row,nbr,features.data(),weights,count,log_scale,direction.data(),logs);if(rc)return rc;
  for(int j=0;j<3;++j){scale[j]=std::exp(logs[j]);if(!std::isfinite(scale[j]))return 3;}
  for(int i=0;i<n;++i)for(int j=0;j<3;++j){size_t k=size_t(i)*3+j;output[k]=pinned[i]?0:direction[k]*scale[j];}
  if(!finite(output.data(),size))return 3;
  std::copy(output.begin(),output.end(),proposal);std::copy(logs,logs+3,next_log);return 0;
 }catch(const std::exception&){return 4;}
}
