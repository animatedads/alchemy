// Two explicit interfaces: acoustic frames -> timed phone symbols;
// phone symbols -> words. The first has no lexical inputs.
#include <oorexxapi.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <limits>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>
namespace {
constexpr int D=13, L=60;
constexpr double INF=std::numeric_limits<double>::infinity();
using Vec=std::array<double,D>;
RexxArrayObject arr(RexxCallContext*c,RexxObjectPtr x,size_t n=0){
 if(!x||!c->IsArray(x))throw std::runtime_error("Expected array");
 auto a=(RexxArrayObject)x; if(n&&c->ArraySize(a)!=n)throw std::runtime_error("Wrong width"); return a;
}
double num(RexxCallContext*c,RexxObjectPtr x){
 double v; if(!x||!c->ObjectToDouble(x,&v)||!std::isfinite(v)||std::abs(v)>1e9)throw std::runtime_error("Invalid scalar");return v;
}
std::string str(RexxCallContext*c,RexxObjectPtr x){
 if(!x||!c->IsString(x))throw std::runtime_error("Expected string");
 return c->ObjectToStringValue(x);
}
Vec vec(RexxCallContext*c,RexxObjectPtr x){
 auto a=arr(c,x,D);Vec v{};for(int k=0;k<D;++k)v[k]=num(c,c->ArrayAt(a,k+1));return v;
}
struct Phone {std::string label,parent; Vec mu,inv; double logv;std::array<double,L+1> dc;};
struct Trace {int prev=-1,dur=0;};
struct State{double cost=INF; int hist=-1;};
struct History{int prev,word;};
struct Node{int parent=-1, depth=0;std::string ph;std::map<std::string,int> children;std::vector<int> ends;};
struct Word{std::string text;double count, cost;};
}
RexxRoutine2(RexxObjectPtr,SpearPhoneStream,RexxArrayObject,frames,RexxArrayObject,params){
 try{
  const int n=context->ArraySize(frames),p=context->ArraySize(params);
  if(n<1||n>6000||p<2||p>256)throw std::runtime_error("Phone stream bounds");
  std::vector<Phone> phones; std::map<std::string,bool> seen;std::map<std::string,int> parentCounts;
  for(int j=1;j<=p;++j){
   auto a=arr(context,context->ArrayAt(params,j));
   if(context->ArraySize(a)!=5&&context->ArraySize(a)!=6)throw std::runtime_error("Invalid acoustic variant");
   Phone q{};q.label=str(context,context->ArrayAt(a,1));q.mu=vec(context,context->ArrayAt(a,2));auto v=vec(context,context->ArrayAt(a,3));
   if(q.label.empty()||seen.count(q.label))throw std::runtime_error("Duplicate phone");
   seen[q.label]=true;q.parent=context->ArraySize(a)==6?str(context,context->ArrayAt(a,6)):q.label;
   if(q.parent.empty())throw std::runtime_error("Missing canonical parent");
   ++parentCounts[q.parent];
   for(int k=0;k<D;++k){if(v[k]<.5)throw std::runtime_error("Variance floor");q.inv[k]=1/v[k];q.logv+=std::log(v[k]);}
   double mu=num(context,context->ArrayAt(a,4)),var=num(context,context->ArrayAt(a,5));
   if(mu<=0||mu>60||var<4)throw std::runtime_error("Duration bounds");
   double z=0;for(int d=1;d<=L;++d){double t=d-mu;q.dc[d]=t*t/(2*var);z+=std::exp(-q.dc[d]);}
   if(!(z>0))throw std::runtime_error("Empty duration distribution");
   for(int d=1;d<=L;++d)q.dc[d]+=std::log(z);
   phones.push_back(q);
  }
  if(parentCounts.size()<2)throw std::runtime_error("Need distinct canonical parents");
  for(auto&q:phones)for(int d=1;d<=L;++d)q.dc[d]+=std::log(double(parentCounts.size()-1))+std::log(double(parentCounts[q.parent]));
  std::vector<double> pref(size_t(n+1)*p,0),dp(size_t(n+1)*p,INF);
  std::vector<Trace> tr(size_t(n+1)*p);
  std::vector<int> first(n+1,-1),second(n+1,-1);
  for(int t=1;t<=n;++t){
   auto f=vec(context,context->ArrayAt(frames,t));
   for(int j=0;j<p;++j){const auto&q=phones[j];double e=q.logv;for(int k=0;k<D;++k){double a=f[k]-q.mu[k];e+=a*a*q.inv[k];}pref[t*p+j]=pref[(t-1)*p+j]+.1*e;}
   for(int j=0;j<p;++j){
    for(int d=1;d<=std::min(t,L);++d){
     int begin=t-d, prev=first[begin];if(prev>=0&&phones[prev].parent==phones[j].parent)prev=second[begin];
     if(begin&&prev<0)continue;
     double cost=(begin?dp[begin*p+prev]:0)+pref[t*p+j]-pref[begin*p+j]+phones[j].dc[d];
     // Uniform transition prior, no English and no word counts.
     if(cost<dp[t*p+j]){dp[t*p+j]=cost;tr[t*p+j]={prev,d};}
    }
    int &a=first[t],&b=second[t];
    if(a<0){a=j;}
    else if(dp[t*p+j]<dp[t*p+a]){
      if(phones[a].parent!=phones[j].parent)b=a;
      a=j;
    }else if(phones[j].parent!=phones[a].parent&&(b<0||dp[t*p+j]<dp[t*p+b]))b=j;
   }
  }
  if(first[n]<0||!std::isfinite(dp[n*p+first[n]]))throw std::runtime_error("No phone path");
  struct Seg{int j,begin,end;};std::vector<Seg> rev;
  for(int t=n,j=first[n];t>0;){if(j<0)throw std::runtime_error("Bad traceback");auto q=tr[t*p+j];if(q.dur<1||q.dur>t)throw std::runtime_error("Bad duration");rev.push_back({j,t-q.dur,t});t-=q.dur;j=q.prev;}
  auto out=context->NewArray(rev.size());size_t i=0;
  for(auto it=rev.rbegin();it!=rev.rend();++it){auto a=context->NewArray(3);context->ArrayPut(a,context->NewStringFromAsciiz(phones[it->j].label.c_str()),1);context->ArrayPut(a,context->WholeNumberToObject(it->begin),2);context->ArrayPut(a,context->WholeNumberToObject(it->end),3);context->ArrayPut(out,a,++i);}
  return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutine2(RexxObjectPtr,SpearPhoneWords,RexxArrayObject,observed,RexxArrayObject,lexicon){
 try{
  size_t n=context->ArraySize(observed),w=context->ArraySize(lexicon);
  if(n>6000||!w||w>20000)throw std::runtime_error("Phone lexical bounds");
  std::vector<Node> trie(1);std::vector<Word> words;std::map<std::string,bool> seen;double total=0;
  for(size_t i=1;i<=w;++i){
   auto a=arr(context,context->ArrayAt(lexicon,i),3);auto text=str(context,context->ArrayAt(a,1));auto seq=arr(context,context->ArrayAt(a,2));double count=num(context,context->ArrayAt(a,3));
   if(text.empty()||seen.count(text)||count<0||context->ArraySize(seq)==0||context->ArraySize(seq)>64)throw std::runtime_error("Bad pronunciation");
   seen[text]=true;int at=0;
   for(size_t j=1;j<=context->ArraySize(seq);++j){auto ph=str(context,context->ArrayAt(seq,j));auto hit=trie[at].children.find(ph);if(hit!=trie[at].children.end())at=hit->second;else{int k=trie.size(),depth=trie[at].depth+1;trie[at].children.emplace(ph,k);trie.push_back({at,depth,ph,{},{}});at=k;}}
   trie[at].ends.push_back(words.size());words.push_back({text,count,0});total+=count+1;
  }
  if(trie.size()>100000||trie.size()*n>40000000)throw std::runtime_error("Phone edit envelope");
  for(auto&x:words)x.cost=.2+.1*(-std::log((x.count+1)/total));
  constexpr double edit=1.0;
  std::vector<State> prev(trie.size()),next(trie.size());
  std::vector<History> history;history.reserve(n);
  auto put=[](State&x,double c,int h){if(c<x.cost)x={c,h};};
  auto closure=[&](std::vector<State>&v){
   // Deletion epsilon arcs, parent before child. Completion (at most
   // one useful word per closure) cannot improve by deleting a whole
   // extra word: all edit and prior costs are strictly positive.
   for(size_t j=1;j<trie.size();++j){const auto&node=trie[j];auto q=v[node.parent];put(v[j],q.cost+edit,q.hist);}
   State best=v[0];int word=-1;
   for(size_t j=1;j<trie.size();++j)for(int k:trie[j].ends){double c=v[j].cost+words[k].cost;if(c<best.cost){best={c,v[j].hist};word=k;}}
   if(word>=0){history.push_back({best.hist,word});best.hist=int(history.size()-1);v[0]=best;
    for(size_t j=1;j<trie.size();++j)put(v[j],best.cost+trie[j].depth*edit,best.hist);}
  };
  prev[0]={0,-1};closure(prev);
  for(size_t t=1;t<=n;++t){
   auto x=str(context,context->ArrayAt(observed,t));if(x=="SIL")continue;
   std::fill(next.begin(),next.end(),State{});
   for(size_t j=0;j<trie.size();++j){
    auto q=prev[j];if(!std::isfinite(q.cost))continue;
    put(next[j],q.cost+edit,q.hist); // extra observed phone
    for(const auto&e:trie[j].children)put(next[e.second],q.cost+(x==e.first?0:edit),q.hist);
   }
   closure(next);prev.swap(next);
  }
  std::vector<std::string> rev;
  for(int h=prev[0].hist;h>=0;h=history[h].prev)rev.push_back(words[history[h].word].text);
  std::string answer;for(auto i=rev.rbegin();i!=rev.rend();++i){if(!answer.empty())answer+=' ';answer+=*i;}
  return context->NewStringFromAsciiz(answer.c_str());
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
// Exact integer-token PER, rolling rows, sufficient envelope for longer
// recordings. Same deterministic tie-break as the original word scorer.
RexxRoutine2(RexxObjectPtr,SpearPhoneErrors,RexxArrayObject,reference,RexxArrayObject,hypothesis){
 try{
  size_t n=context->ArraySize(reference),m=context->ArraySize(hypothesis);
  if(n>60000||m>60000||(n&&m>1000000000/n))throw std::runtime_error("PER work envelope");
  std::map<std::string,int> symbols;std::vector<int> a,b;
  auto encode=[&](RexxArrayObject x,std::vector<int>&v){
   for(size_t i=1;i<=context->ArraySize(x);++i){
    auto sym=str(context,context->ArrayAt(x,i));
    auto it=symbols.emplace(sym,int(symbols.size())).first;v.push_back(it->second);
   }
  };
  encode(reference,a);encode(hypothesis,b);
  struct Cell{int cost,s,d,i;};std::vector<Cell> prev(m+1),curr(m+1);
  for(size_t j=0;j<=m;++j)prev[j]={int(j),0,0,int(j)};
  for(size_t i=1;i<=n;++i){
   curr[0]={int(i),0,int(i),0};
   for(size_t j=1;j<=m;++j){
    Cell q=prev[j-1];if(a[i-1]!=b[j-1]){++q.cost;++q.s;}
    Cell d=prev[j];++d.cost;++d.d;if(d.cost<q.cost)q=d;
    Cell ins=curr[j-1];++ins.cost;++ins.i;if(ins.cost<q.cost)q=ins;
    curr[j]=q;
   }
   prev.swap(curr);
  }
  auto q=prev[m];auto out=context->NewArray(5);
  context->ArrayPut(out,context->WholeNumberToObject(q.s),1);
  context->ArrayPut(out,context->WholeNumberToObject(q.d),2);
  context->ArrayPut(out,context->WholeNumberToObject(q.i),3);
  context->ArrayPut(out,context->WholeNumberToObject(n),4);
  context->ArrayPut(out,context->WholeNumberToObject(q.cost),5);return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
// Within one canonical phone, cluster complete phone-interval mean
// vectors, standardized using pooled frame variance. No words or accent
// labels enter clustering. Return stable assignments for this fit;
// candidate variant IDs are local to the checkpoint.
RexxRoutine2(RexxObjectPtr,SpearClusterVariants,RexxArrayObject,points,RexxArrayObject,scales){
 try{
  size_t n=context->ArraySize(points);if(!n||n>100000)throw std::runtime_error("Variant cluster bounds");
  auto v=vec(context,scales);std::vector<Vec>x;Vec mean{};
  for(size_t i=1;i<=n;++i){auto a=vec(context,context->ArrayAt(points,i));for(int k=0;k<D;++k){if(v[k]<.5)throw std::runtime_error("Bad clustering scale");a[k]/=std::sqrt(v[k]);mean[k]+=a[k]/double(n);}x.push_back(a);}
  auto distance=[](const Vec&a,const Vec&b){double z=0;for(int k=0;k<D;++k){double d=a[k]-b[k];z+=d*d;}return z;};
  std::vector<int> labels(n,0);
  for(int K=std::min(4,std::max(1,int(n/40)));K>=1;--K){
   std::vector<Vec> center;size_t first=0;
   for(size_t i=1;i<n;++i)if(distance(x[i],mean)>distance(x[first],mean))first=i;
   center.push_back(x[first]);
   while(int(center.size())<K){double best=-1;size_t at=0;for(size_t i=0;i<n;++i){double d=INF;for(const auto&c:center)d=std::min(d,distance(x[i],c));if(d>best){best=d;at=i;}}center.push_back(x[at]);}
   std::vector<int> counts(K);
   for(int round=0;round<16;++round){
    std::fill(counts.begin(),counts.end(),0);std::vector<Vec> sums(K);
    for(size_t i=0;i<n;++i){int at=0;double best=distance(x[i],center[0]);for(int j=1;j<K;++j){double d=distance(x[i],center[j]);if(d<best){best=d;at=j;}}
     labels[i]=at;++counts[at];for(int k=0;k<D;++k)sums[at][k]+=x[i][k];
    }
    for(int j=0;j<K;++j)if(counts[j])for(int k=0;k<D;++k)center[j][k]=sums[j][k]/counts[j];
   }
   if(K==1||*std::min_element(counts.begin(),counts.end())>=10)break;
  }
  auto out=context->NewArray(n);for(size_t i=0;i<n;++i)context->ArrayPut(out,context->WholeNumberToObject(labels[i]+1),i+1);return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(SpearPhoneStream,SpearPhoneStream),REXX_TYPED_ROUTINE(SpearPhoneWords,SpearPhoneWords),REXX_TYPED_ROUTINE(SpearPhoneErrors,SpearPhoneErrors),REXX_TYPED_ROUTINE(SpearClusterVariants,SpearClusterVariants),REXX_LAST_ROUTINE()};
RexxPackageEntry spearphonetic_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"spearphonetic","0.1-dev5",NULL,NULL,routines,NULL};
OOREXX_GET_PACKAGE(spearphonetic)
