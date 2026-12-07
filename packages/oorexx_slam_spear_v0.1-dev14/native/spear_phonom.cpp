// SPEAR/Phonom dev10 private joint decoder. The supplied Phonom SLAM
// model is independent; use its exact hierarchical score, no retraining.
// Native bounded trie/beam numerical kernel; ooRexx owns policy and I/O.
#include <oorexxapi.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <limits>
#include <sstream>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>
namespace {
constexpr double INF=std::numeric_limits<double>::infinity();
constexpr int NP=40,SIL=39;
const std::array<std::string,NP> PHONE={"AA","AE","AH","AO","AW","AY","B","CH","D","DH","EH","ER","EY","F","G","HH","IH","IY","JH","K","L","M","N","NG","OW","OY","P","R","S","SH","T","TH","UH","UW","V","W","Y","Z","ZH","SIL"};
void require(bool ok,const char* what){if(!ok)throw std::runtime_error(what);}
uint64_t pairkey(int a,int b){return (uint64_t(uint32_t(a))<<32)|uint32_t(b);}
int phone(const std::string&s){auto it=std::find(PHONE.begin(),PHONE.end(),s);require(it!=PHONE.end(),"Invalid canonical phone");return int(it-PHONE.begin());}
std::vector<std::string> split(const std::string&s,char sep){std::vector<std::string> v;size_t b=0;for(;;){size_t e=s.find(sep,b);v.push_back(s.substr(b,e-b));if(e==std::string::npos)break;b=e+1;}return v;}
std::vector<std::string> words(const std::string&s){std::istringstream st(s);std::vector<std::string> v;std::string w;while(st>>w)v.push_back(w);return v;}
int integer(const std::string&s,int lo,int hi){require(!s.empty(),"Missing integer");size_t pos=0;long x=std::stol(s,&pos);require(pos==s.size()&&x>=lo&&x<=hi,"Integer bounds");return int(x);}
double scalar(const std::string&s,double lo,double hi){require(!s.empty(),"Missing score");size_t pos=0;double x=std::stod(s,&pos);require(pos==s.size()&&std::isfinite(x)&&x>=lo&&x<=hi,"Score bounds");return x;}
std::string rexstr(RexxCallContext*c,RexxObjectPtr x){require(x&&c->IsString(x),"Expected string");return c->ObjectToStringValue(x);}
RexxArrayObject rexarr(RexxCallContext*c,RexxObjectPtr x,size_t n){require(x&&c->IsArray(x),"Expected array");auto a=(RexxArrayObject)x;require(c->ArraySize(a)==n,"Array width");return a;}
struct Node {std::array<int,NP> child;std::vector<int> ends;int parent,depth;double maxPrior=0;
 Node(int p=-1,int d=0):parent(p),depth(d){child.fill(-1);}
};
struct Word{std::string text;double prior;std::vector<int> terminals;std::vector<std::vector<int>> pronunciation;};
struct Counts{int total=0;std::unordered_map<int,int> c;};
struct Model{
 std::vector<Word> lex;std::vector<Node> trie{Node{}};std::unordered_map<std::string,int> ids;
 std::unordered_map<int,Counts> bi;std::unordered_map<uint64_t,Counts> tri;
 int start=-1,unknown=-1;bool gb=false;
 double corpusTokens=894150;
 int id(const std::string&s){auto it=ids.find(s);if(it!=ids.end())return it->second;int n=int(ids.size());ids.emplace(s,n);return n;}
 int lookup(const std::string&s)const{auto it=ids.find(s);return it==ids.end()?-1:it->second;}
 Model(const std::string&dir){
  // Full GB canonical inventory remains in Phonom. Only this temporary
  // compatibility view projects six extra vowels to existing acoustic
  // parents. No graph arcs or acoustic labels are relabelled or invented.
  std::ifstream profile(dir+"/profile.tsv");
  if(profile){std::string line;std::getline(profile,line);require(line=="PROFILE\ten-GB-RP","Unsupported Phonom profile");
   std::getline(profile,line);require(line=="PHONES\tAA AE AH AO AW AX AY B CH D DH EA EH ER EY F G HH IA IH IX IY JH K L LO M N NG OW OY P R S SH T TH UA UH UW V W Y Z ZH","Unexpected British inventory");
   std::getline(profile,line);require(line=="ALIAS\tQ\tT","Unexpected British allophone alias");require(!std::getline(profile,line),"Unexpected profile rows");
   gb=true;corpusTokens=414435;
  }
  std::ifstream in(dir+"/words.tsv");require(bool(in),"Cannot open Phonom words");
  std::string line;
  while(std::getline(in,line)){
   require(line.size()<4096&&lex.size()<150000,"Phonom word bounds");
   auto r=split(line,'\t');require(r.size()==4&&!r[0].empty()&&r[0].size()<=128&&words(r[0]).size()==1,"Phonom word row");
   require(!ids.count(r[0]),"Duplicate Phonom word");int w=id(r[0]);double prior=scalar(r[1],1,1e9)/1e9;
   auto vars=split(r[3],'|');require(!vars.empty()&&vars.size()<=64,"Pronunciation bounds");
   Word wr{r[0],prior,{},{}};
   for(const auto&v:vars){auto seq=words(v);require(!seq.empty()&&seq.size()<=48,"Phone sequence bounds");int n=0;std::vector<int> encoded;trie[n].maxPrior=std::max(trie[n].maxPrior,prior);
    for(const auto&s:seq){std::string coarse=s;
     if(gb){if(s=="LO")coarse="AA";else if(s=="AX")coarse="AH";else if(s=="IX")coarse="IY";else if(s=="IA")coarse="IH";else if(s=="EA")coarse="EH";else if(s=="UA")coarse="UH";}
     int p=phone(coarse);require(p!=SIL,"SIL in pronunciation");encoded.push_back(p);int nx=trie[n].child[p];if(nx<0){require(trie.size()<1000000,"Trie bound");nx=int(trie.size());int depth=trie[n].depth+1;trie[n].child[p]=nx;trie.emplace_back(n,depth);}n=nx;trie[n].maxPrior=std::max(trie[n].maxPrior,prior);}
    if(std::find(wr.terminals.begin(),wr.terminals.end(),n)==wr.terminals.end()){wr.terminals.push_back(n);wr.pronunciation.push_back(encoded);trie[n].ends.push_back(w);}
    else if(gb)wr.pronunciation.push_back(std::move(encoded));
   }lex.push_back(std::move(wr));
  }
  require(!lex.empty(),"Empty Phonom model");
  start=id("<s>");unknown=id("<unk>");
  readCounts(dir+"/bigrams.tsv",false);readCounts(dir+"/trigrams.tsv",true);
 }
 void readCounts(const std::string&path,bool trigram){
  std::ifstream in(path);require(bool(in),"Cannot open Phonom counts");std::string line;int rows=0;
  while(std::getline(in,line)){require(++rows<=500000&&line.size()<1024,"Context bounds");auto v=split(line,'\t');require(v.size()==4,"Context width");auto ctx=words(v[0]);require(ctx.size()==(trigram?2u:1u),"Context key width");int w=lookup(v[2]);require(w>=0&&w<int(lex.size()),"Context word not in model");
   int a=id(ctx[0]);int b=trigram?id(ctx[1]):a;int t=integer(v[1],1,1000000000),c=integer(v[3],1,t);
   auto&dst=trigram?tri[pairkey(a,b)]:bi[b];
   require(!dst.total||dst.total==t,"Context total disagreement");dst.total=t;require(dst.c.emplace(w,c).second,"Duplicate context word");
  }
 }
 const Counts* bctx(int p1)const{auto it=bi.find(p1);return it==bi.end()?nullptr:&it->second;}
 const Counts* tctx(int p2,int p1)const{auto it=tri.find(pairkey(p2,p1));return it==tri.end()?nullptr:&it->second;}
 static int count(const Counts*ctx,int w){if(!ctx)return 0;auto it=ctx->c.find(w);return it==ctx->c.end()?0:it->second;}
 double score(int p2,int p1,int w,int mode)const{
  double prior=lex.at(w).prior,p=prior;if(!mode)return p;const auto*b=bctx(p1);const auto*t=tctx(p2,p1);
  p=(count(b,w)+30*p)/((b?b->total:0)+30.0);p=(count(t,w)+8*p)/((t?t->total:0)+8.0);return mode==2?.5*prior+.5*p:p;
 }
};
struct Arc{int ph;std::string variant;double delta;bool selected,eligible;};
struct Event{int begin,end;std::vector<Arc> arcs;};
std::vector<Event> graph(const std::string&path){
 std::ifstream in(path);require(bool(in),"Cannot open acoustic hypotheses");
 std::string line;std::getline(in,line);require(line=="start_ms\tend_ms\tevidence_start_ms\tcanonical\tvariant\tacoustic_cost\tduration_cost\tvariant_cost\tevent_cost\tlocal_cost\tlocal_delta\tlocal_rank\tselected\tfusion_eligible","Unexpected graph schema");
 std::vector<Event> events;int rows=0;int last=-1;
 while(std::getline(in,line)){
  require(++rows<=2400000&&line.size()<4096,"Graph row bounds");auto r=split(line,'\t');require(r.size()==14,"Graph width");int a=integer(r[0],0,21600000),b=integer(r[1],1,21600000),e=integer(r[2],0,21600000);require(b>a&&b>e,"Bad graph interval");
  if(events.empty()||a!=events.back().begin){require(a==(events.empty()?0:events.back().end)&&events.size()<60000,"Graph continuity");events.push_back({a,b,{}});last=0;}
  auto&ev=events.back();require(ev.end==b&&ev.arcs.size()<40,"Graph event bounds");int ph=phone(r[3]);require(std::none_of(ev.arcs.begin(),ev.arcs.end(),[&](const Arc&z){return z.ph==ph;}),"Duplicate graph phone");
  bool selected=integer(r[12],0,1),eligible=integer(r[13],0,1);int rank=integer(r[11],1,40);require(rank>last,"Graph rank order");last=rank;
  require(!r[4].empty()&&r[4].size()<=128,"Variant bounds");double d=0;
  if(r[10]!="NA"){d=scalar(r[10],0,1e9);if(!ev.arcs.empty())require(d>=ev.arcs.back().delta,"Graph delta order");else require(d==0,"Graph initial delta");}
  else require(!eligible&&selected&&r[4]=="NO-FRAME","Invalid unscored arc");
  if(eligible){require(e==a,"Shifted eligible arc");}
  if(!ev.arcs.empty())require(eligible==ev.arcs[0].eligible,"Inconsistent graph eligibility");
  ev.arcs.push_back({ph,r[4],d,selected,eligible});
 }
 require(!events.empty(),"Empty graph");
 for(auto&ev:events){require(std::count_if(ev.arcs.begin(),ev.arcs.end(),[](const Arc&a){return a.selected;})==1,"Missing/duplicate selected arc");}
 return events;
}
// For each context, exact maximum descendant score across the unigram
// bound and known context rows. Cache bounded by number of histories.
struct ContextLook{double scale=1;std::unordered_map<int,double> prefix;};
struct Lookahead {
 const Model&m;int contextual;double weight;std::unordered_map<uint64_t,ContextLook> cache;
 double penalty(double p)const{return -weight*std::log(std::max(1e-15,p));}
 double lookup(int n,int w2,int w1){if(!n||weight==0)return 0;double p=m.trie[n].maxPrior;if(!contextual)return penalty(p);
  auto key=pairkey(w2,w1);auto it=cache.find(key);
  if(it==cache.end()){
   if(cache.size()>=2048)cache.clear();
   ContextLook x;auto b=m.bctx(w1);auto t=m.tctx(w2,w1);x.scale=30.0/((b?b->total:0)+30.0)*8.0/((t?t->total:0)+8.0);if(contextual==2)x.scale=.5+.5*x.scale;
   auto add=[&](const Counts*ctx){if(!ctx)return;for(const auto&kv:ctx->c){int w=kv.first;double s=m.score(w2,w1,w,contextual);for(int terminal:m.lex[w].terminals)for(int j=terminal;j>0;j=m.trie[j].parent){auto f=x.prefix.find(j);if(f==x.prefix.end())x.prefix.emplace(j,s);else if(f->second<s)f->second=s;}}};
   add(b);add(t);it=cache.emplace(key,std::move(x)).first;
  }
  const auto&x=it->second;p*=x.scale;auto f=x.prefix.find(n);if(f!=x.prefix.end())p=std::max(p,f->second);return penalty(p);
 }
};
struct Key{int node,w2,w1,last;bool operator==(const Key&o)const{return node==o.node&&w2==o.w2&&w1==o.w1&&last==o.last;}};
struct Hash{size_t operator()(const Key&k)const{size_t h=std::hash<uint64_t>{}(pairkey(k.w2,k.w1));h^=size_t(k.node)*0x9e3779b9;h^=size_t(k.last+1)*0x85ebca6b;return h;}};
struct State{Key key;double cost,rank;int trace,arc,word;};
struct Trace{int prev,arc,word;};
struct Path{std::vector<Trace> events;double objective;};
Path decode(const Model&m,const std::vector<Event>&evs,int beam,int contextual,double weight,double cap,double unknownCost,double wordBias){
 require(beam>=4&&beam<=256&&weight>=0&&weight<=4&&(cap==-1||(cap>=0&&cap<=100))&&unknownCost>=0&&unknownCost<=100&&wordBias>=-5&&wordBias<=5,"Joint policy bounds");
 std::vector<Trace> traces;traces.reserve(evs.size()*size_t(beam));
 std::vector<State> prev{{{0,m.start,m.start,-1},0,0,-1,-1,-1}};
 Lookahead look{m,contextual,weight,{}};
 auto better=[](const State&a,const State&b){if(a.rank!=b.rank)return a.rank<b.rank;if(a.cost!=b.cost)return a.cost<b.cost;if(a.key.node!=b.key.node)return a.key.node<b.key.node;if(a.key.w2!=b.key.w2)return a.key.w2<b.key.w2;if(a.key.w1!=b.key.w1)return a.key.w1<b.key.w1;if(a.key.last!=b.key.last)return a.key.last<b.key.last;if(a.trace!=b.trace)return a.trace<b.trace;return a.arc<b.arc;};
 for(const auto&e:evs){
  const Arc*chosen=&*std::find_if(e.arcs.begin(),e.arcs.end(),[](const Arc&a){return a.selected;});
  std::unordered_map<Key,size_t,Hash> index;std::vector<State> next;next.reserve(beam*24);
  auto put=[&](Key k,double cost,int trace,int arc,int word){auto it=index.find(k);if(it==index.end()){index.emplace(k,next.size());next.push_back({k,cost,0,trace,arc,word});}else{auto&old=next[it->second];if(cost<old.cost)old={k,cost,0,trace,arc,word};}};
  for(const auto&s:prev)for(size_t ai=0;ai<e.arcs.size();++ai){
   const auto&a=e.arcs[ai];if(!a.selected&&(cap<0||!a.eligible||a.delta>chosen->delta+cap))continue;
   double base=s.cost+(a.eligible?a.delta:0)+((a.ph==s.key.last&&a.ph!=SIL)?1.5:0);
   Key k=s.key;k.last=a.ph;
   if(a.ph==SIL){put(k,base,s.trace,int(ai),-1);continue;}
   int child=m.trie[k.node].child[a.ph];
   if(child>=0){
    Key open=k;open.node=child;put(open,base,s.trace,int(ai),-1);
    for(int w:m.trie[child].ends){
     Key closed{0,k.w1,w,a.ph};double lc=look.penalty(m.score(k.w2,k.w1,w,contextual))+wordBias;
     put(closed,base+lc,s.trace,int(ai),w);
    }
   }
   // An unmatched acoustic sequence is explicitly unknown, never an
   // invented word. Close the existing prefix plus this observed phone.
   // Unknown cost includes an additional 0.8 per observed prefix phone.
   Key fallback{0,k.w1,m.unknown,a.ph};
   put(fallback,base+unknownCost+.8*m.trie[k.node].depth,s.trace,int(ai),m.unknown);
  }
  require(!next.empty(),"No joint state");
  for(auto&s:next)s.rank=s.cost+look.lookup(s.key.node,s.key.w2,s.key.w1)+(s.key.node?wordBias:0);
  std::sort(next.begin(),next.end(),better);
  // Preserve several completed paths (word boundaries are latent).
  std::vector<State> retained;retained.reserve(beam);size_t reserve=std::max(1,beam/8);
  for(const auto&s:next){if(s.key.node==0){retained.push_back(s);if(retained.size()==reserve)break;}}
  for(const auto&s:next){if(retained.size()>=size_t(beam))break;bool found=std::any_of(retained.begin(),retained.end(),[&](const State&x){return x.key==s.key;});if(!found)retained.push_back(s);}
  std::sort(retained.begin(),retained.end(),better);
  for(auto&s:retained){traces.push_back({s.trace,s.arc,s.word});s.trace=int(traces.size()-1);}
  prev.swap(retained);
 }
 const State*end=nullptr;for(const auto&s:prev)if(s.key.node==0&&(!end||s.cost<end->cost))end=&s;
 require(end,"No completed joint path");Path out{{},end->cost};out.events.reserve(evs.size());
 for(int t=end->trace;t>=0;t=traces[t].prev)out.events.push_back(traces[t]);
 require(out.events.size()==evs.size(),"Broken joint traceback");std::reverse(out.events.begin(),out.events.end());return out;
}
// Projection of the independent Phonom model onto a continuous phone
// predictor. No speaker audio or caption used to learn these transitions.
// Counts within words use model word priors; cross-word positions use
// observed word-pair counts, split across pronunciation variants.
struct PhonePrior{
 static constexpr int P=39,START=39,Q=40;
 std::array<double,P> single{};
 std::array<std::array<double,P>,Q> bi{};
 std::vector<double> tri=std::vector<double>(Q*Q*P,0);
 std::array<double,Q> btotal{};
 std::array<double,Q*Q> ttotal{};
 double all=0;
 static size_t at(int a,int b,int c){return (size_t(a)*Q+b)*P+c;}
 PhonePrior(const Model&m){
  // The dev1 model metadata pins 894,150 in-lexicon training tokens.
  for(const auto&w:m.lex){double weight=w.prior*m.corpusTokens/w.pronunciation.size();
   for(const auto&q:w.pronunciation)for(size_t i=0;i<q.size();++i){
    int c=q[i];single[c]+=weight;
    if(i>=1)bi[q[i-1]][c]+=weight;
    if(i>=2)tri[at(q[i-2],q[i-1],c)]+=weight;
   }
  }
  // Boundary bigram and trigram counts; only known previous words.
  for(const auto&kv:m.bi){if(kv.first<0||kv.first>=int(m.lex.size()))continue;
   const auto&w=m.lex[kv.first];
   for(const auto&e:kv.second.c){const auto&v=m.lex[e.first];double weight=double(e.second)/(w.pronunciation.size()*v.pronunciation.size());
    for(const auto&a:w.pronunciation)for(const auto&b:v.pronunciation){
     int last=a.back(),first=b.front();
     bi[last][first]+=weight;
     if(a.size()>=2)tri[at(a[a.size()-2],last,first)]+=weight;
     if(b.size()>=2)tri[at(last,first,b[1])]+=weight;
    }
   }
  }
  for(double x:single)all+=x;
  for(int a=0;a<Q;++a)for(int c=0;c<P;++c)btotal[a]+=bi[a][c];
  for(int a=0;a<Q;++a)for(int b=0;b<Q;++b)for(int c=0;c<P;++c)ttotal[a*Q+b]+=tri[at(a,b,c)];
 }
 double neglog(int a,int b,int c,int order)const{
  double p=(single[c]+1)/(all+P);
  if(order>=2)p=(bi[b][c]+30*p)/(btotal[b]+30);
  if(order>=3)p=(tri[at(a,b,c)]+30*p)/(ttotal[a*Q+b]+30);
  return -std::log(p);
 }
};
struct PState{int a,b;double cost;int trace;};
Path phoneDecode(const Model&m,const std::vector<Event>&evs,double weight,double cap,int order){
 require(weight>=0&&weight<=4&&cap>=0&&cap<=100&&order>=1&&order<=3,"Phone projection policy");
 PhonePrior prior(m);std::vector<Trace> trace;trace.reserve(evs.size()*64);
 std::vector<PState> prev{{PhonePrior::START,PhonePrior::START,0,-1}};
 bool prevSil=true;
 for(const auto&e:evs){
  auto chosen=std::find_if(e.arcs.begin(),e.arcs.end(),[](const Arc&a){return a.selected;});
  bool sil=chosen->ph==SIL;
  std::array<int,PhonePrior::Q*PhonePrior::Q> index;index.fill(-1);
  std::vector<PState> next;std::vector<Trace> links;
  auto put=[&](int a,int b,double cost,int h,int arc){
   int&idx=index[a*PhonePrior::Q+b];
   if(idx<0){idx=int(next.size());next.push_back({a,b,cost,-1});links.push_back({h,arc,-1});}
   else if(cost<next[idx].cost){next[idx].cost=cost;links[idx]={h,arc,-1};}
  };
  for(const auto&s:prev)for(size_t j=0;j<e.arcs.size();++j){
   const auto&a=e.arcs[j];
   // Prediction cannot cause, delete, or revise silence. SIL passes
   // through unchanged and does not reset phonetic history.
   if((a.ph==SIL)!=sil)continue;
   if(!a.selected&&(!a.eligible||a.delta>chosen->delta+cap))continue;
   double base=s.cost+(a.eligible?a.delta:0);
   if(sil)put(s.a,s.b,base,s.trace,int(j));
   else{
    double rep=!prevSil&&s.b==a.ph?1.5:0;
    put(s.b,a.ph,base+rep+weight*prior.neglog(s.a,s.b,a.ph,order),s.trace,int(j));
   }
  }
  require(!next.empty(),"No projected phone path");
  for(size_t j=0;j<next.size();++j){trace.push_back(links[j]);next[j].trace=int(trace.size()-1);}
  prev.swap(next);prevSil=sil;
 }
 auto best=std::min_element(prev.begin(),prev.end(),[](const PState&a,const PState&b){return a.cost<b.cost;});
 Path out{{},best->cost};out.events.reserve(evs.size());
 for(int t=best->trace;t>=0;t=trace[t].prev)out.events.push_back(trace[t]);
 require(out.events.size()==evs.size(),"Broken projected traceback");std::reverse(out.events.begin(),out.events.end());return out;
}
RexxObjectPtr serialize(RexxCallContext*c,const Model&m,const std::vector<Event>&evs,const Path&path){
  auto out=c->NewArray(2);auto rows=c->NewArray(evs.size());
  for(size_t i=0;i<evs.size();++i){const auto&e=evs[i];const auto&r=path.events[i];require(r.arc>=0&&size_t(r.arc)<e.arcs.size(),"Invalid traced arc");const auto&a=e.arcs[r.arc];auto row=c->NewArray(8);
   std::string word=r.word<0?"":(r.word==m.unknown?"<unk>":m.lex.at(r.word).text);
   c->ArrayPut(row,c->WholeNumberToObject(e.begin),1);c->ArrayPut(row,c->WholeNumberToObject(e.end),2);c->ArrayPut(row,c->NewStringFromAsciiz(PHONE[a.ph].c_str()),3);c->ArrayPut(row,c->NewStringFromAsciiz(a.variant.c_str()),4);c->ArrayPut(row,c->NewStringFromAsciiz(word.c_str()),5);
   c->ArrayPut(row,c->WholeNumberToObject(a.selected),6);c->ArrayPut(row,c->DoubleToObject(a.delta),7);c->ArrayPut(row,c->WholeNumberToObject(a.eligible),8);c->ArrayPut(rows,row,i+1);
  }
  c->ArrayPut(out,rows,1);c->ArrayPut(out,c->DoubleToObject(path.objective),2);return out;
}
// Native lexical search with ooRexx topic objects at word closures.
// Topic evidence is exogenous and time-scoped; it is never updated by this beam.
struct SKey {Key base;int start;bool operator==(const SKey&o)const{return base==o.base&&start==o.start;}};
struct SHash {size_t operator()(const SKey&k)const{return Hash{}(k.base)^(size_t(k.start+1)*0x27d4eb2d);}};
struct WordSemantic {double gain;RexxObjectPtr observation;};
struct STrace {int prev,arc,word,start;double lexical,bonus;RexxObjectPtr observation;};
struct SState {SKey key;double cost,rank;STrace edge;int trace;};
struct SResult {std::vector<STrace> events;double cost;};
std::vector<SResult> semanticDecode(RexxCallContext*c,RexxObjectPtr policy,const Model&m,const std::vector<Event>&evs,
 int beam,int contextMode,double weight,double cap,double unknownCost,double wordBias,double topicCap,int paths){
 require(beam>=4&&beam<=256&&contextMode>=0&&contextMode<=2&&weight>=0&&weight<=4&&cap>=-1&&cap<=100&&unknownCost>=0&&unknownCost<=100&&wordBias>=-5&&wordBias<=5&&topicCap>=0&&topicCap<=10&&paths>=1&&paths<=8,"Semantic policy bounds");
 require(cap==-1||cap>=0,"Invalid arc cap");
 std::unordered_map<uint64_t,WordSemantic> semantic;
 auto annotate=[&](int w,int start)->WordSemantic{
  auto id=pairkey(w,start);auto old=semantic.find(id);if(old!=semantic.end())return old->second;
  require(semantic.size()<250000,"Semantic callback cache bound");
  const std::string word=w==m.unknown?"<unk>":m.lex.at(w).text;
  auto ws=c->NewStringFromAsciiz(word.c_str());auto tm=c->WholeNumberToObject(start);
  auto x=c->SendMessage2(policy,"ANNOTATE",ws,tm);
  if(c->CheckCondition())throw std::runtime_error("Topic annotation failed");
  auto row=rexarr(c,x,2);double gain=0;
  require(c->ObjectToDouble(c->ArrayAt(row,1),&gain)&&std::isfinite(gain)&&gain>=-1&&gain<=1,"Topic gain outside bounds");
  auto o=c->ArrayAt(row,2);require(o&&o!=c->Nil(),"Native observation required");
  // Keep the returned array (and observation) rooted for the duration of
  // this native call. The actual objects are returned rather than rendered.
  WordSemantic out{gain,o};semantic.emplace(id,out);
  c->ReleaseLocalReference(ws);c->ReleaseLocalReference(tm);
  return out;
 };
 std::vector<STrace> traces;traces.reserve(evs.size()*size_t(beam));
 std::vector<SState> prev{{{{0,m.start,m.start,-1},-1},0,0,{-1,-1,-1,-1,0,0,NULLOBJECT},-1}};
 Lookahead look{m,contextMode,weight,{}};
 auto better=[](const SState&a,const SState&b){
  if(a.rank!=b.rank)return a.rank<b.rank;
  if(a.cost!=b.cost)return a.cost<b.cost;
  const auto&x=a.key.base;const auto&y=b.key.base;
  if(x.node!=y.node)return x.node<y.node;
  if(x.w2!=y.w2)return x.w2<y.w2;
  if(x.w1!=y.w1)return x.w1<y.w1;
  if(x.last!=y.last)return x.last<y.last;
  if(a.key.start!=b.key.start)return a.key.start<b.key.start;
  if(a.edge.prev!=b.edge.prev)return a.edge.prev<b.edge.prev;
  return a.edge.arc<b.edge.arc;
 };
 for(const auto&e:evs){
  const auto&chosen=*std::find_if(e.arcs.begin(),e.arcs.end(),[](const Arc&a){return a.selected;});
  std::unordered_map<SKey,size_t,SHash> index;std::vector<SState> next;next.reserve(beam*24);
  auto put=[&](SKey key,double cost,STrace trace){
   auto it=index.find(key);
   if(it==index.end()){index.emplace(key,next.size());next.push_back({key,cost,0,trace,-1});}
   else if(cost<next[it->second].cost)next[it->second]={key,cost,0,trace,-1};
  };
  for(const auto&s:prev)for(size_t ai=0;ai<e.arcs.size();++ai){
   const auto&a=e.arcs[ai];
   // Like the conservative continuous projection: language cannot invent
   // or erase a silence. Seam-ineligible candidates cannot be revised.
   if((a.ph==SIL)!=(chosen.ph==SIL))continue;
   if(!a.selected&&(cap<0||!a.eligible||a.delta>chosen.delta+cap))continue;
   double base=s.cost+(a.eligible?a.delta:0)+((a.ph==s.key.base.last&&a.ph!=SIL)?1.5:0);
   auto k=s.key;k.base.last=a.ph;
   STrace tr{s.trace,int(ai),-1,-1,0,0,NULLOBJECT};
   if(a.ph==SIL){put(k,base,tr);continue;}
   int start=k.base.node==0?e.begin:k.start;
   require(start>=0,"Open word lacks time");
   int child=m.trie[k.base.node].child[a.ph];
   if(child>=0){
    SKey open=k;open.base.node=child;open.start=start;put(open,base,tr);
    for(int w:m.trie[child].ends){
     double lc=look.penalty(m.score(k.base.w2,k.base.w1,w,contextMode))+wordBias;
     auto sem=annotate(w,start);double bonus=topicCap*sem.gain;
     SKey closed{{0,k.base.w1,w,a.ph},-1};
     put(closed,base+lc-bonus,{s.trace,int(ai),w,start,lc,bonus,sem.observation});
    }
   }
   // Unknown spans are observed phones too, never a fabricated word.
   double lc=unknownCost+.8*m.trie[k.base.node].depth;
   auto sem=annotate(m.unknown,start);
   put({{0,k.base.w1,m.unknown,a.ph},-1},base+lc,{s.trace,int(ai),m.unknown,start,lc,0,sem.observation});
  }
  require(!next.empty(),"No semantic search state");
  for(auto&s:next)s.rank=s.cost+look.lookup(s.key.base.node,s.key.base.w2,s.key.base.w1)+(s.key.base.node?wordBias-topicCap:0);
  std::sort(next.begin(),next.end(),better);
  std::vector<SState> retained;retained.reserve(beam);
  size_t reserve=std::max(1,beam/8);
  for(const auto&s:next)if(s.key.base.node==0){retained.push_back(s);if(retained.size()==reserve)break;}
  for(const auto&s:next){
   if(retained.size()>=size_t(beam))break;
   if(std::none_of(retained.begin(),retained.end(),[&](const SState&x){return x.key==s.key;}))retained.push_back(s);
  }
  std::sort(retained.begin(),retained.end(),better);
  for(auto&s:retained){traces.push_back(s.edge);s.trace=int(traces.size()-1);}
  prev.swap(retained);
 }
 std::vector<SResult> out;
 for(const auto&s:prev)if(s.key.base.node==0){
  SResult p{{},s.cost};p.events.reserve(evs.size());
  for(int t=s.trace;t>=0;t=traces[t].prev)p.events.push_back(traces[t]);
  require(p.events.size()==evs.size(),"Broken semantic traceback");
  std::reverse(p.events.begin(),p.events.end());out.push_back(std::move(p));
  if(out.size()==size_t(paths))break;
 }
 require(!out.empty(),"No completed semantic path");return out;
}
RexxObjectPtr serializeSemantic(RexxCallContext*c,const std::vector<Event>&evs,const std::vector<SResult>&paths){
 auto out=c->NewArray(paths.size());
 for(size_t k=0;k<paths.size();++k){
  const auto&p=paths[k];auto result=c->NewArray(2);auto rows=c->NewArray(evs.size());
  for(size_t i=0;i<evs.size();++i){
   const auto&e=evs[i];const auto&t=p.events[i];const auto&a=e.arcs.at(t.arc);auto row=c->NewArray(11);
   c->ArrayPut(row,c->WholeNumberToObject(e.begin),1);c->ArrayPut(row,c->WholeNumberToObject(e.end),2);
   c->ArrayPut(row,c->NewStringFromAsciiz(PHONE[a.ph].c_str()),3);c->ArrayPut(row,c->NewStringFromAsciiz(a.variant.c_str()),4);
   c->ArrayPut(row,c->WholeNumberToObject(a.selected),5);c->ArrayPut(row,c->DoubleToObject(a.delta),6);c->ArrayPut(row,c->WholeNumberToObject(a.eligible),7);
   c->ArrayPut(row,t.observation?t.observation:c->Nil(),8);c->ArrayPut(row,t.start>=0?c->WholeNumberToObject(t.start):c->Nil(),9);
   c->ArrayPut(row,c->DoubleToObject(t.lexical),10);c->ArrayPut(row,c->DoubleToObject(t.bonus),11);c->ArrayPut(rows,row,i+1);
  }
  c->ArrayPut(result,rows,1);c->ArrayPut(result,c->DoubleToObject(p.cost),2);c->ArrayPut(out,result,k+1);
 }
 return out;
}

RexxObjectPtr error(RexxCallContext*c,const std::exception&e){c->RaiseException1(Rexx_Error_Invalid_argument_user_defined,c->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutine2(RexxObjectPtr,SpearPhonomScores,RexxStringObject,modelDir,RexxArrayObject,queries){
 try{Model m(context->StringData(modelDir));size_t n=context->ArraySize(queries);require(n>0&&n<=1000,"Query bounds");auto out=context->NewArray(n);
  for(size_t i=1;i<=n;++i){auto q=rexarr(context,context->ArrayAt(queries,i),3);auto p2=rexstr(context,context->ArrayAt(q,1));auto p1=rexstr(context,context->ArrayAt(q,2));auto word=rexstr(context,context->ArrayAt(q,3));int w=m.lookup(word);require(w>=0&&w<int(m.lex.size()),"Query word absent");context->ArrayPut(out,context->DoubleToObject(1e9*m.score(m.lookup(p2),m.lookup(p1),w,true)),i);}return out;
 }catch(const std::exception&e){return error(context,e);}
}
RexxRoutine8(RexxObjectPtr,SpearPhonomDecode,RexxStringObject,modelDir,RexxStringObject,graphPath,int,beam,int,useContext,double,weight,double,cap,double,unknownCost,double,wordBias){
 try{require(useContext>=0&&useContext<=2,"Context policy");require(std::isfinite(weight)&&std::isfinite(cap)&&std::isfinite(unknownCost)&&std::isfinite(wordBias),"Nonfinite joint policy");
  Model m(context->StringData(modelDir));auto evs=graph(context->StringData(graphPath));auto path=decode(m,evs,beam,useContext,weight,cap,unknownCost,wordBias);
  return serialize(context,m,evs,path);
 }catch(const std::exception&e){return error(context,e);}
}
RexxRoutine5(RexxObjectPtr,SpearPhonomPhoneDecode,RexxStringObject,modelDir,RexxStringObject,graphPath,double,weight,double,cap,int,order){
 try{require(std::isfinite(weight)&&std::isfinite(cap),"Nonfinite phone projection policy");
  Model m(context->StringData(modelDir));auto evs=graph(context->StringData(graphPath));return serialize(context,m,evs,phoneDecode(m,evs,weight,cap,order));
 }catch(const std::exception&e){return error(context,e);}
}
RexxRoutine4(RexxObjectPtr,SpearPhonomSemanticDecode,RexxStringObject,modelDir,RexxStringObject,graphPath,RexxObjectPtr,policy,RexxArrayObject,options){
 try{
  require(context->ArraySize(options)==8,"Semantic options width");
  double v[8];for(size_t i=0;i<8;++i)require(context->ObjectToDouble(context->ArrayAt(options,i+1),&v[i])&&std::isfinite(v[i]),"Invalid semantic option");
  require(v[0]>=4&&v[0]<=256&&v[0]==std::floor(v[0])&&v[1]>=0&&v[1]<=2&&v[1]==std::floor(v[1])&&v[7]>=1&&v[7]<=8&&v[7]==std::floor(v[7]),"Semantic integer policy");
  Model m(context->StringData(modelDir));auto evs=graph(context->StringData(graphPath));
  return serializeSemantic(context,evs,semanticDecode(context,policy,m,evs,int(v[0]),int(v[1]),v[2],v[3],v[4],v[5],v[6],int(v[7])));
 }catch(const std::exception&e){if(context->CheckCondition())return NULLOBJECT;return error(context,e);}
}
RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(SpearPhonomScores,SpearPhonomScores),REXX_TYPED_ROUTINE(SpearPhonomDecode,SpearPhonomDecode),REXX_TYPED_ROUTINE(SpearPhonomPhoneDecode,SpearPhonomPhoneDecode),REXX_TYPED_ROUTINE(SpearPhonomSemanticDecode,SpearPhonomSemanticDecode),REXX_LAST_ROUTINE()};
RexxPackageEntry spearphonom_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"spearphonom","0.1-dev14",NULL,NULL,routines,NULL};
OOREXX_GET_PACKAGE(spearphonom)
