// SPEAR dev8: 5 ms acoustic ticks, onset/body/release allophone prototypes.
// No lexical inputs or word probabilities in this package.
#include <oorexxapi.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <complex>
#include <cstdint>
#include <cstring>
#include <limits>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>
namespace {
constexpr int D=28, B=14, N=512, W=240, H=80, MEL=24, L=120;
constexpr double PI=3.14159265358979323846, INF=std::numeric_limits<double>::infinity();
using Vec=std::array<double,D>;
using Base=std::array<double,B>;
using FFT=std::array<std::complex<double>,N>;
RexxArrayObject arr(RexxCallContext*c,RexxObjectPtr x,size_t n=0){
 if(!x||!c->IsArray(x))throw std::runtime_error("Expected array");
 auto a=(RexxArrayObject)x;if(n&&c->ArraySize(a)!=n)throw std::runtime_error("Wrong array width");return a;
}
double num(RexxCallContext*c,RexxObjectPtr x){double v;if(!x||!c->ObjectToDouble(x,&v)||!std::isfinite(v)||std::abs(v)>1e12)throw std::runtime_error("Invalid number");return v;}
int integer(RexxCallContext*c,RexxObjectPtr x,int lo,int hi){double v=num(c,x);if(v<lo||v>hi||std::floor(v)!=v)throw std::runtime_error("Integer bounds");return int(v);}
std::string str(RexxCallContext*c,RexxObjectPtr x){if(!x||!c->IsString(x))throw std::runtime_error("Expected string");return c->ObjectToStringValue(x);}
Vec read(RexxCallContext*c,RexxObjectPtr x){auto a=arr(c,x,D);Vec v{};for(int i=0;i<D;++i)v[i]=num(c,c->ArrayAt(a,i+1));return v;}
RexxArrayObject write(RexxCallContext*c,const Vec&v){auto a=c->NewArray(D);for(int i=0;i<D;++i)c->ArrayPut(a,c->DoubleToObject(v[i]),i+1);return a;}
void fft(FFT&x){
 for(int i=1,j=0;i<N;++i){int bit=N>>1;for(;j&bit;bit>>=1)j^=bit;j^=bit;if(i<j)std::swap(x[i],x[j]);}
 for(int len=2;len<=N;len*=2){const auto w=std::polar(1.0,-2*PI/len);for(int i=0;i<N;i+=len){std::complex<double> p=1;for(int j=0;j<len/2;++j){auto u=x[i+j],v=p*x[i+j+len/2];x[i+j]=u+v;x[i+j+len/2]=u-v;p*=w;}}}
}
double hz2mel(double x){return 2595*std::log10(1+x/700);}
double mel2hz(double x){return 700*(std::pow(10,x/2595)-1);}
double sample(const unsigned char*p,int n,int i){i=std::clamp(i,0,n-1);unsigned v=p[2*i]+256u*p[2*i+1];return (v>=32768?int(v)-65536:int(v))/32768.0;}
struct Extract {
 std::array<double,W> window{};
 std::array<std::array<double,N/2+1>,MEL> mel{};
 std::array<std::array<double,MEL>,13>dct{};
 Extract(){for(int j=0;j<W;++j)window[j]=.54-.46*std::cos(2*PI*j/(W-1));double e[MEL+2];for(int m=0;m<MEL+2;++m)e[m]=mel2hz(hz2mel(80)+(hz2mel(7600)-hz2mel(80))*m/(MEL+1));
 for(int m=0;m<MEL;++m)for(int k=0;k<=N/2;++k){double f=16000.0*k/N;mel[m][k]=std::max(0.0,std::min((f-e[m])/(e[m+1]-e[m]),(e[m+2]-f)/(e[m+2]-e[m+1])));}
 for(int d=0;d<13;++d)for(int m=0;m<MEL;++m)dct[d][m]=std::sqrt(2.0/MEL)*std::cos(PI*(d+1)*(m+.5)/MEL);}
 Base at(const unsigned char*p,int n,int center)const{
 FFT x{};double energy=0;for(int j=0;j<W;++j){int i=center-W/2+j;double s=sample(p,n,i);energy+=s*s;x[j]=(s-.97*sample(p,n,i-1))*window[j];}
 fft(x);std::array<double,N/2+1> power{};for(int k=0;k<=N/2;++k)power[k]=std::norm(x[k]);
 std::array<double,MEL> bands{};for(int m=0;m<MEL;++m){double z=0;for(int k=0;k<=N/2;++k)z+=mel[m][k]*power[k];bands[m]=std::log(std::max(1e-10,z));}
 Base b{};for(int d=0;d<13;++d)for(int m=0;m<MEL;++m)b[d]+=dct[d][m]*bands[m];b[13]=std::log(std::max(1e-10,energy/W));return b;
 }
};
std::vector<Vec> features(RexxCallContext*c,RexxStringObject pcm){
 size_t len=c->StringLength(pcm);if(len<2||len%2||len>32000u*120)throw std::runtime_error("PCM bounds");
 int samples=int(len/2),n=(samples+H-1)/H;auto bytes=reinterpret_cast<const unsigned char*>(c->StringData(pcm));
 static const Extract extract;std::vector<Base> a(n);std::vector<double> energies;
 for(int t=0;t<n;++t){a[t]=extract.at(bytes,samples,std::min(samples-1,t*H+H/2));energies.push_back(a[t][13]);}
 auto at=energies.begin()+n/2;std::nth_element(energies.begin(),at,energies.end());double center=*at;
 for(auto&b:a)b[13]-=center;
 std::vector<Vec> f(n);for(int t=0;t<n;++t)for(int k=0;k<B;++k){f[t][k]=a[t][k];f[t][k+B]=(a[std::min(n-1,t+2)][k]-a[std::max(0,t-2)][k])/2;}
 return f;
}
struct Moments {int n=0;Vec m{},m2{};
 void add(const Vec&x){++n;for(int k=0;k<D;++k){double d=x[k]-m[k];m[k]+=d/n;m2[k]+=d*(x[k]-m[k]);}}
 void merge(const Moments&o){if(!o.n)return;if(!n){*this=o;return;}int total=n+o.n;for(int k=0;k<D;++k){double d=o.m[k]-m[k];m[k]+=d*o.n/total;m2[k]+=o.m2[k]+d*d*double(n)*o.n/total;}n=total;}
 Vec variances()const{Vec v{};for(int k=0;k<D;++k)v[k]=std::max(k<B?.5:.08,m2[k]/std::max(1,n-1));return v;}
};
RexxArrayObject writeMom(RexxCallContext*c,const Moments&x){auto a=c->NewArray(3);c->ArrayPut(a,c->WholeNumberToObject(x.n),1);c->ArrayPut(a,write(c,x.m),2);c->ArrayPut(a,write(c,x.m2),3);return a;}
Moments readMom(RexxCallContext*c,RexxObjectPtr x){auto a=arr(c,x,3);Moments m;m.n=integer(c,c->ArrayAt(a,1),0,1000000);m.m=read(c,c->ArrayAt(a,2));m.m2=read(c,c->ArrayAt(a,3));for(double v:m.m2)if(v< -1e-8)throw std::runtime_error("Negative moment");return m;}
static_assert(sizeof(double)==8 && std::numeric_limits<double>::is_iec559,"Requires binary64");
constexpr size_t PACKED_MOMENTS=3*(4+2*D*8);
void appendLE(std::string& out,uint64_t v,int bytes){for(int i=0;i<bytes;++i)out.push_back(char((v>>(8*i))&255));}
uint64_t readLE(const unsigned char*&p,int bytes){uint64_t v=0;for(int i=0;i<bytes;++i)v|=uint64_t(*p++)<<(8*i);return v;}
RexxStringObject packMoments(RexxCallContext*c,const std::array<Moments,3>&ms){
 std::string b;b.reserve(PACKED_MOMENTS);
 for(const auto&m:ms){appendLE(b,uint64_t(m.n),4);for(const Vec* v:{&m.m,&m.m2})for(double x:*v){uint64_t u;std::memcpy(&u,&x,8);appendLE(b,u,8);}}
 return c->NewString(b.data(),b.size());
}
std::array<Moments,3> unpackMoments(RexxCallContext*c,RexxObjectPtr obj){
 if(!obj||!c->IsString(obj))throw std::runtime_error("Expected compact moments");
 auto s=(RexxStringObject)obj;if(c->StringLength(s)!=PACKED_MOMENTS)throw std::runtime_error("Compact moment width");
 auto p=reinterpret_cast<const unsigned char*>(c->StringData(s));std::array<Moments,3> out;
 for(auto&m:out){uint64_t n=readLE(p,4);if(n>120)throw std::runtime_error("Compact count bounds");m.n=int(n);for(Vec* v:{&m.m,&m.m2})for(double&x:*v){uint64_t u=readLE(p,8);std::memcpy(&x,&u,8);if(!std::isfinite(x)||std::abs(x)>1e12)throw std::runtime_error("Compact scalar");}for(double x:m.m2)if(x< -1e-8)throw std::runtime_error("Negative compact M2");}
 return out;
}
struct Piece {int duration;std::array<Moments,3> states;Moments all;};
int phase(int i,int d){int a=(d+1)/3,b=(2*d+1)/3;return i<a?0:(i<b?1:2);}
struct Gaussian {Vec mu,inv;double logv=0;};
struct Model {std::string id,parent;double duration,var,prior;int maxD;std::array<Gaussian,3> g;};
struct Trace{int prev=-1,d=0;};
double distance(const Vec&a,const Vec&b){double d=0;for(int k=0;k<D;++k){double t=a[k]-b[k];d+=t*t;}return d;}
}
RexxObjectPtr observe(RexxCallContext*context,RexxStringObject pcm,RexxArrayObject intervals,bool compact){
 try{
  auto f=features(context,pcm);size_t n=context->ArraySize(intervals);if(!n||n>5000)throw std::runtime_error("Interval bounds");
  auto out=context->NewArray(n);int last=0,ms=int(context->StringLength(pcm)/32);
  for(size_t i=1;i<=n;++i){
   auto a=arr(context,context->ArrayAt(intervals,i),3);auto ph=str(context,context->ArrayAt(a,1));int st=integer(context,context->ArrayAt(a,2),0,ms),en=integer(context,context->ArrayAt(a,3),1,ms);
   if(ph.empty()||st<last||en<=st)throw std::runtime_error("Overlapping or empty labels");
   last=en;
   // Center-assigned 5ms cells: include short events instead of demanding
   // a full 25ms window completely inside the teacher phone boundaries.
   int lo=(st+2)/5,hi=std::min(int(f.size()),(en+2)/5);if(hi<=lo)throw std::runtime_error("No temporal ticks");
   int d=hi-lo;std::array<Moments,3> m;for(int j=0;j<d;++j)m[phase(j,d)].add(f[lo+j]);
   auto row=context->NewArray(3);RexxObjectPtr stats;
   if(compact)stats=packMoments(context,m);else{auto a=context->NewArray(3);for(int j=0;j<3;++j)context->ArrayPut(a,writeMom(context,m[j]),j+1);stats=a;}
   context->ArrayPut(row,context->NewStringFromAsciiz(ph.c_str()),1);context->ArrayPut(row,context->WholeNumberToObject(d),2);context->ArrayPut(row,stats,3);context->ArrayPut(out,row,i);
  }return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutine2(RexxObjectPtr,SpearTemporalObserve,RexxStringObject,pcm,RexxArrayObject,intervals){return observe(context,pcm,intervals,false);}
RexxRoutine2(RexxObjectPtr,SpearRollingObserve,RexxStringObject,pcm,RexxArrayObject,intervals){return observe(context,pcm,intervals,true);}
RexxRoutine2(RexxObjectPtr,SpearTemporalFit,RexxArrayObject,pieces,int,maxVariants){
 try{
  size_t n=context->ArraySize(pieces);if(!n||n>60000||maxVariants<1||maxVariants>4)throw std::runtime_error("Fit bounds");
  std::vector<Piece> a;Moments pooled;std::array<Moments,3> parentStates;
  for(size_t i=1;i<=n;++i){
   auto row=arr(context,context->ArrayAt(pieces,i),3);Piece p{};p.duration=integer(context,context->ArrayAt(row,2),1,L);auto obj=context->ArrayAt(row,3);
   if(context->IsArray(obj)){auto stats=arr(context,obj,3);for(int j=0;j<3;++j)p.states[j]=readMom(context,context->ArrayAt(stats,j+1));}
   else p.states=unpackMoments(context,obj);
   for(int j=0;j<3;++j){p.all.merge(p.states[j]);parentStates[j].merge(p.states[j]);}
   if(p.all.n!=p.duration)throw std::runtime_error("Moment count/tick mismatch");
   pooled.merge(p.all);a.push_back(p);
  }
  Vec scale=pooled.variances();std::vector<Vec>x;
  for(const auto&p:a){Vec v{};for(int k=0;k<D;++k)v[k]=(p.all.m[k]-pooled.m[k])/std::sqrt(scale[k]);x.push_back(v);}
  std::vector<int> label(n,0),counts;int K=std::min(maxVariants,std::max(1,int(n/60)));
  for(;K>=1;--K){
   std::vector<Vec> centers;size_t first=0;Vec zero{};for(size_t i=1;i<n;++i)if(distance(x[i],zero)>distance(x[first],zero))first=i;centers.push_back(x[first]);
   while(int(centers.size())<K){size_t at=0;double best=-1;for(size_t i=0;i<n;++i){double d=INF;for(const auto&c:centers)d=std::min(d,distance(x[i],c));if(d>best){best=d;at=i;}}centers.push_back(x[at]);}
   for(int r=0;r<16;++r){counts.assign(K,0);std::vector<Vec> sum(K);for(size_t i=0;i<n;++i){int at=0;double best=distance(x[i],centers[0]);for(int j=1;j<K;++j){double d=distance(x[i],centers[j]);if(d<best){best=d;at=j;}}label[i]=at;++counts[at];for(int k=0;k<D;++k)sum[at][k]+=x[i][k];}for(int j=0;j<K;++j)if(counts[j])for(int k=0;k<D;++k)centers[j][k]=sum[j][k]/counts[j];}
   if(K==1||*std::min_element(counts.begin(),counts.end())>=15)break;
  }
  auto out=context->NewArray(K);
  for(int j=0;j<K;++j){
   Moments all;std::array<Moments,3> state;double mean=0,m2=0;int count=0;
   for(size_t i=0;i<n;++i)if(label[i]==j){const auto&p=a[i];all.merge(p.all);for(int q=0;q<3;++q)state[q].merge(p.states[q]);++count;double delta=p.duration-mean;mean+=delta/count;m2+=delta*(p.duration-mean);}
   if(!count)throw std::runtime_error("Empty variant");
   auto row=context->NewArray(7);context->ArrayPut(row,context->WholeNumberToObject(j+1),1);context->ArrayPut(row,context->WholeNumberToObject(count),2);context->ArrayPut(row,context->DoubleToObject(mean),3);context->ArrayPut(row,context->DoubleToObject(std::max(4.0,m2/std::max(1,count-1))),4);context->ArrayPut(row,context->WholeNumberToObject(all.n),5);
   auto gaussians=context->NewArray(4);
   // Light shrinkage for sparse phases; blend phase mean and variance
   // with the variant's aggregate instead of inventing a missing state.
   auto globalVar=all.variances();
   for(int q=0;q<4;++q){const Moments&m=q==3?all:state[q];Vec u{},v{};auto mv=m.variances();double weight=q==3?1.0:double(m.n)/(m.n+12.0);
    for(int k=0;k<D;++k){u[k]=weight*m.m[k]+(1-weight)*all.m[k];double diff=m.m[k]-all.m[k];v[k]=std::max(k<B?.5:.08,weight*mv[k]+(1-weight)*globalVar[k]+weight*(1-weight)*diff*diff);}
    auto g=context->NewArray(3);context->ArrayPut(g,context->WholeNumberToObject(m.n),1);context->ArrayPut(g,write(context,u),2);context->ArrayPut(g,write(context,v),3);context->ArrayPut(gaussians,g,q+1);
   }
   context->ArrayPut(row,gaussians,6);context->ArrayPut(row,context->WholeNumberToObject(int(n)),7);context->ArrayPut(out,row,j+1);
  }return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxObjectPtr decode(RexxCallContext*context,RexxStringObject pcm,RexxArrayObject params,int states,double eventPenalty,int topK){
 try{
  if(topK<0||topK>40||(states!=1&&states!=3)||!std::isfinite(eventPenalty)||eventPenalty< -2||eventPenalty>8)throw std::runtime_error("Decode policy");
  auto f=features(context,pcm);int n=int(f.size()),p=int(context->ArraySize(params));if(n<1||n>24000||p<2||p>160)throw std::runtime_error("Decode bounds");
  std::vector<Model> models;std::map<std::string,int> seen,parents;
  for(int j=1;j<=p;++j){auto a=arr(context,context->ArrayAt(params,j),6);Model m{};m.id=str(context,context->ArrayAt(a,1));m.parent=str(context,context->ArrayAt(a,2));m.duration=num(context,context->ArrayAt(a,3));m.var=num(context,context->ArrayAt(a,4));double probability=num(context,context->ArrayAt(a,5));m.prior=-.5*std::log(probability);if(m.id.empty()||m.parent.empty()||seen.count(m.id)||m.duration<1||m.duration>L||m.var<4||probability<=0||probability>1||!std::isfinite(m.prior))throw std::runtime_error("Invalid model");
   seen[m.id]=j;++parents[m.parent];m.maxD=std::clamp(int(std::ceil(m.duration+4*std::sqrt(m.var))),12,L);
   if(m.parent=="SIL")m.maxD=L;
   auto gs=arr(context,context->ArrayAt(a,6),3);
   for(int q=0;q<3;++q){auto g=arr(context,context->ArrayAt(gs,q+1),2);m.g[q].mu=read(context,context->ArrayAt(g,1));auto v=read(context,context->ArrayAt(g,2));for(int k=0;k<D;++k){if(v[k]<(k<B?.5:.08)-1e-10)throw std::runtime_error("Variance floor");m.g[q].inv[k]=1/v[k];m.g[q].logv+=std::log(v[k]);}}
   models.push_back(m);
  }
  if(parents.size()<2)throw std::runtime_error("Need multiple parents");
  std::vector<double> pref(size_t(n+1)*p*3,0),dp(size_t(n+1)*p,INF);std::vector<Trace> tr(size_t(n+1)*p);
  std::vector<int> first(n+1,-1),second(n+1,-1);
  auto pre=[&](int t,int j,int q)->double&{return pref[(size_t(t)*p+j)*3+q];};
  constexpr double AS=.035;
  for(int t=1;t<=n;++t)for(int j=0;j<p;++j)for(int q=0;q<3;++q){const auto&g=models[j].g[q];double v=g.logv;for(int k=0;k<D;++k){double d=f[t-1][k]-g.mu[k];v+=d*d*g.inv[k];}pre(t,j,q)=pre(t-1,j,q)+AS*v;}
  // Acoustic and duration scores are identical to dev7. The alternative
  // exporter uses these same component costs for the committed boundaries.
  auto acousticCost=[&](int b,int t,int j){int d=t-b;
   if(states==1)return pre(t,j,0)-pre(b,j,0);
   int q1=b+(d+1)/3,q2=b+(2*d+1)/3;
   return pre(q1,j,0)-pre(b,j,0)+pre(q2,j,1)-pre(q1,j,1)+pre(t,j,2)-pre(q2,j,2);
  };
  auto durationCost=[&](int d,int j){double z=d-models[j].duration;return z*z/(2*models[j].var);};
  // Separate event penalty from number of phonemes. Use relative duration
  // energy (zero near the mode), not a per-segment log normalizer that
  // silently rewards under-segmentation. Permit adjacent repeated phones
  // with a fixed additional cost; repeated SIL is allowed freely.
  for(int t=1;t<=n;++t){
   for(int j=0;j<p;++j){const auto&m=models[j];for(int d=1;d<=std::min(t,m.maxD);++d){int b=t-d,prev=first[b];double prefix=0;
     if(b){if(prev<0)continue;prefix=dp[b*p+prev];if(models[prev].parent==m.parent&&m.parent!="SIL"){prefix+=1.5;int other=second[b];if(other>=0&&dp[b*p+other]<prefix){prev=other;prefix=dp[b*p+other];}}}
     double cost=prefix+acousticCost(b,t,j)+durationCost(d,j)+eventPenalty+m.prior;
     if(cost<dp[t*p+j]){dp[t*p+j]=cost;tr[t*p+j]={prev,d};}
    }
    int&a=first[t],&b=second[t];if(a<0)a=j;else if(dp[t*p+j]<dp[t*p+a]){if(models[a].parent!=m.parent)b=a;a=j;}else if(models[a].parent!=m.parent&&(b<0||dp[t*p+j]<dp[t*p+b]))b=j;
   }
  }
  if(first[n]<0||!std::isfinite(dp[n*p+first[n]]))throw std::runtime_error("No temporal path");
  struct Seg{int j,start,end;};std::vector<Seg> rev;
  for(int t=n,j=first[n];t>0;){if(j<0)throw std::runtime_error("Broken path");auto x=tr[t*p+j];if(x.d<1||x.d>t)throw std::runtime_error("Bad duration");rev.push_back({j,t-x.d,t});t-=x.d;j=x.prev;}
  struct Alternative{int model;double ac,dur,total;};
  auto out=context->NewArray(rev.size());size_t pos=0;
  for(auto it=rev.rbegin();it!=rev.rend();++it){
   auto a=context->NewArray(topK?5:4);const auto&m=models[it->j];
   context->ArrayPut(a,context->NewStringFromAsciiz(m.id.c_str()),1);context->ArrayPut(a,context->NewStringFromAsciiz(m.parent.c_str()),2);
   context->ArrayPut(a,context->WholeNumberToObject(it->start),3);context->ArrayPut(a,context->WholeNumberToObject(it->end),4);
   if(topK){
    // Fixed-boundary, one best scoring variant per parent. The Viterbi
    // path's canonical arc is mandatory even when outside the top K.
    // No lexical input, contextual transition costs or posterior claims.
    std::map<std::string,Alternative> best;
    int d=it->end-it->start;
    for(int j=0;j<p;++j){
     const auto&v=models[j];if(d>v.maxD)continue;
     double ac=acousticCost(it->start,it->end,j),dur=durationCost(d,j);
     Alternative alt{j,ac,dur,ac+dur+eventPenalty+v.prior};
     auto found=best.find(v.parent);
     if(found==best.end()||alt.total<found->second.total||(alt.total==found->second.total&&j==it->j))best.insert_or_assign(v.parent,alt);
    }
    std::vector<Alternative> sorted;for(const auto&kv:best)sorted.push_back(kv.second);
    std::sort(sorted.begin(),sorted.end(),[](const Alternative&x,const Alternative&y){if(x.total!=y.total)return x.total<y.total;return x.model<y.model;});
    if(sorted.empty())throw std::runtime_error("Empty hypotheses");
    int chosen=-1;
    for(size_t j=0;j<sorted.size();++j)if(models[sorted[j].model].parent==m.parent)chosen=int(j);
    if(chosen<0||sorted[chosen].model!=it->j)throw std::runtime_error("Chosen arc inconsistent");
    auto alts=context->NewArray(std::min(size_t(topK),sorted.size())+(chosen>=topK?1:0));size_t ai=0;
    for(size_t j=0;j<sorted.size();++j){
     if(j>=size_t(topK)&&int(j)!=chosen)continue;
     const auto&v=sorted[j];const auto&model=models[v.model];auto row=context->NewArray(10);
     context->ArrayPut(row,context->NewStringFromAsciiz(model.id.c_str()),1);context->ArrayPut(row,context->NewStringFromAsciiz(model.parent.c_str()),2);
     context->ArrayPut(row,context->DoubleToObject(v.ac),3);context->ArrayPut(row,context->DoubleToObject(v.dur),4);context->ArrayPut(row,context->DoubleToObject(model.prior),5);context->ArrayPut(row,context->DoubleToObject(eventPenalty),6);context->ArrayPut(row,context->DoubleToObject(v.total),7);
     context->ArrayPut(row,context->DoubleToObject(v.total-sorted[0].total),8);context->ArrayPut(row,context->WholeNumberToObject(j+1),9);context->ArrayPut(row,context->WholeNumberToObject(int(j)==chosen),10);
     context->ArrayPut(alts,row,++ai);
    }
    context->ArrayPut(a,alts,5);
   }
   context->ArrayPut(out,a,++pos);
  }return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutine4(RexxObjectPtr,SpearTemporalDecode,RexxStringObject,pcm,RexxArrayObject,params,int,states,double,eventPenalty){return decode(context,pcm,params,states,eventPenalty,0);}
RexxRoutine5(RexxObjectPtr,SpearTemporalHypotheses,RexxStringObject,pcm,RexxArrayObject,params,int,states,double,eventPenalty,int,topK){
 if(topK<1||topK>40){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz("Hypothesis K must be 1..40"));return NULLOBJECT;}
 return decode(context,pcm,params,states,eventPenalty,topK);
}
RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(SpearTemporalObserve,SpearTemporalObserve),REXX_TYPED_ROUTINE(SpearRollingObserve,SpearRollingObserve),REXX_TYPED_ROUTINE(SpearTemporalFit,SpearTemporalFit),REXX_TYPED_ROUTINE(SpearTemporalDecode,SpearTemporalDecode),REXX_TYPED_ROUTINE(SpearTemporalHypotheses,SpearTemporalHypotheses),REXX_LAST_ROUTINE()};
RexxPackageEntry speartemporal_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"speartemporal","0.1-dev8",NULL,NULL,routines,NULL};
OOREXX_GET_PACKAGE(speartemporal)
