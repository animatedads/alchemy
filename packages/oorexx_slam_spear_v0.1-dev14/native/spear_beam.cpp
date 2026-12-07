// Native bounded unigram lexical-trie Viterbi, shared SPEAR Gaussian models.
// Exact minimum-cost search within the admitted vocabulary; no hidden LM.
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
constexpr size_t D=13;
using Frame=std::array<double,D>;
constexpr double INF=std::numeric_limits<double>::infinity();
RexxArrayObject arr(RexxCallContext*c,RexxObjectPtr x,size_t n=0){
    if(!x||!c->IsArray(x))throw std::runtime_error("Expected Array");
    auto a=(RexxArrayObject)x;
    if(n&&c->ArraySize(a)!=n)throw std::runtime_error("Unexpected Array width");
    return a;
}
double num(RexxCallContext*c,RexxObjectPtr x){
    double v;if(!x||!c->ObjectToDouble(x,&v)||!std::isfinite(v)||std::abs(v)>1e9)
        throw std::runtime_error("Invalid scalar");
    return v;
}
std::string str(RexxCallContext*c,RexxObjectPtr x){
    if(!x||!c->IsString(x))throw std::runtime_error("Expected String");
    return c->ObjectToStringValue(x);
}
Frame frame(RexxCallContext*c,RexxObjectPtr v){
    auto a=arr(c,v,D); Frame f{};
    for(size_t i=0;i<D;++i)f[i]=num(c,c->ArrayAt(a,i+1));
    return f;
}
struct Phone{Frame mean,inv;double logv,stay,exit;};
struct Word{std::string text;double count,cost;};
struct Node{int ph; std::map<int,int> child;std::vector<int> terminal;};
struct State{double cost=INF;int hist=-1;};
struct History{int prev,word;};
}
RexxRoutine5(RexxObjectPtr,SpearLexicalDecode,RexxArrayObject,frames,RexxArrayObject,phoneParams,RexxArrayObject,words,double,acousticScale,double,wordPenalty){
 try{
    size_t n=context->ArraySize(frames),p=context->ArraySize(phoneParams),w=context->ArraySize(words);
    if(!n||n>6000||!p||p>256||!w||w>20000||!(acousticScale>0&&acousticScale<=10)||!std::isfinite(wordPenalty)||wordPenalty<0||wordPenalty>100)
        throw std::runtime_error("Lexical decoder bounds");
    std::map<std::string,int> pi;std::vector<Phone> phones;
    for(size_t i=1;i<=p;++i){
        auto a=arr(context,context->ArrayAt(phoneParams,i),4);
        auto label=str(context,context->ArrayAt(a,1));
        if(label.empty()||pi.count(label))throw std::runtime_error("Duplicate phone");
        auto mean=frame(context,context->ArrayAt(a,2)),var=frame(context,context->ArrayAt(a,3));
        double duration=num(context,context->ArrayAt(a,4));
        if(duration<=0||duration>60)throw std::runtime_error("Unsupported duration");
        double ep=std::min(0.95,1.0/std::max(1.05,duration));
        Phone q{mean,{},0,-std::log(1-ep),-std::log(ep)};
        for(size_t k=0;k<D;++k){if(var[k]<.5)throw std::runtime_error("Variance below floor");q.inv[k]=1/var[k];q.logv+=std::log(var[k]);}
        pi.emplace(label,phones.size());phones.push_back(q);
    }
    std::vector<Node> trie{{-1,{},{}}};std::vector<Word> lex;std::map<std::string,int> seen;
    double total=0;
    for(size_t i=1;i<=w;++i){
        auto a=arr(context,context->ArrayAt(words,i),3);
        auto label=str(context,context->ArrayAt(a,1));auto seq=arr(context,context->ArrayAt(a,2));
        auto count=num(context,context->ArrayAt(a,3));
        if(label.empty()||seen.count(label)||count<0||context->ArraySize(seq)==0||context->ArraySize(seq)>64)
            throw std::runtime_error("Invalid lexical item");
        int at=0;
        for(size_t j=1;j<=context->ArraySize(seq);++j){
            auto code=str(context,context->ArrayAt(seq,j));auto found=pi.find(code);
            if(found==pi.end())throw std::runtime_error("Untrained lexical phone");
            int ph=found->second;auto it=trie[at].child.find(ph);
            if(it!=trie[at].child.end())at=it->second;
            else{int next=trie.size();trie[at].child.emplace(ph,next);trie.push_back({ph,{},{}});at=next;}
        }
        seen[label]=lex.size();trie[at].terminal.push_back(lex.size());
        lex.push_back({label,count,0});if(label!="@SIL")total+=count+1;
    }
    if(trie.size()>100000||trie.size()*n>40000000||total<=0)throw std::runtime_error("Lexical work envelope exceeded");
    for(auto& a:lex)a.cost=a.text=="@SIL"?0:wordPenalty-std::log((a.count+1)/total);
    std::vector<State> prev(trie.size()),next(trie.size());
    std::vector<History> history; history.reserve(n+1);
    std::vector<double> emission(p);
    auto put=[](State& s,double cost,int h){if(cost<s.cost)s={cost,h};};
    auto complete=[&](){
        State best;int bestWord=-1;
        for(size_t j=1;j<trie.size();++j){
            if(!std::isfinite(prev[j].cost))continue;
            for(int word:trie[j].terminal){
                double cost=prev[j].cost+phones[trie[j].ph].exit+lex[word].cost;
                if(cost<best.cost){best={cost,prev[j].hist};bestWord=word;}
            }
        }
        if(bestWord>=0&&lex[bestWord].text!="@SIL"){
            history.push_back({best.hist,bestWord});best.hist=static_cast<int>(history.size()-1);
        }
        return best;
    };
    for(size_t t=1;t<=n;++t){
        auto f=frame(context,context->ArrayAt(frames,t));
        for(size_t j=0;j<p;++j){
            const auto& a=phones[j];double q=a.logv;
            for(size_t k=0;k<D;++k){double v=f[k]-a.mean[k];q+=v*v*a.inv[k];}
            emission[j]=acousticScale*.5*q;
        }
        std::fill(next.begin(),next.end(),State{});
        State boundary=t==1?State{0,-1}:complete();
        if(std::isfinite(boundary.cost))
            for(auto edge:trie[0].child)put(next[edge.second],boundary.cost+emission[edge.first],boundary.hist);
        for(size_t j=1;j<trie.size();++j){
            if(!std::isfinite(prev[j].cost))continue;
            auto& node=trie[j];auto& ph=phones[node.ph];
            put(next[j],prev[j].cost+ph.stay+emission[node.ph],prev[j].hist);
            for(auto edge:node.child)put(next[edge.second],prev[j].cost+ph.exit+emission[edge.first],prev[j].hist);
        }
        prev.swap(next);
    }
    auto result=complete();
    auto out=context->NewArray(2);
    if(!std::isfinite(result.cost)){
        context->ArrayPut(out,context->NewStringFromAsciiz(""),1);
        context->ArrayPut(out,context->Nil(),2);return out;
    }
    std::vector<std::string> reverse;
    for(int h=result.hist;h>=0;h=history[h].prev)reverse.push_back(lex[history[h].word].text);
    std::string text;
    for(auto it=reverse.rbegin();it!=reverse.rend();++it){if(!text.empty())text+=' ';text+=*it;}
    context->ArrayPut(out,context->NewStringFromAsciiz(text.c_str()),1);
    context->ArrayPut(out,context->DoubleToObject(result.cost),2);return out;
 }catch(const std::exception& e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
// Whole-recording WER, exactly the original diagonal/deletion/insertion
// tie order; rolling rows, bounded work and no transcript output.
RexxRoutine2(RexxObjectPtr,SpearWordErrors,RexxArrayObject,reference,RexxArrayObject,hypothesis){
 try{
    size_t n=context->ArraySize(reference),m=context->ArraySize(hypothesis);
    if(n>25000||m>25000||(n&&m>100000000/n))throw std::runtime_error("WER work envelope exceeded");
    std::vector<std::string> r,h;r.reserve(n);h.reserve(m);
    for(size_t i=1;i<=n;++i)r.push_back(str(context,context->ArrayAt(reference,i)));
    for(size_t i=1;i<=m;++i)h.push_back(str(context,context->ArrayAt(hypothesis,i)));
    struct Cell{size_t cost,s,d,i;};std::vector<Cell> a(m+1),b(m+1);
    for(size_t j=0;j<=m;++j)a[j]={j,0,0,j};
    for(size_t i=1;i<=n;++i){
        b[0]={i,0,i,0};
        for(size_t j=1;j<=m;++j){
            Cell best=a[j-1];if(r[i-1]!=h[j-1]){++best.cost;++best.s;}
            Cell del=a[j];++del.cost;++del.d;
            if(del.cost<best.cost)best=del;
            Cell ins=b[j-1];++ins.cost;++ins.i;
            if(ins.cost<best.cost)best=ins;
            b[j]=best;
        }
        a.swap(b);
    }
    auto q=a[m];auto out=context->NewArray(5);
    context->ArrayPut(out,context->WholeNumberToObject(q.s),1);
    context->ArrayPut(out,context->WholeNumberToObject(q.d),2);
    context->ArrayPut(out,context->WholeNumberToObject(q.i),3);
    context->ArrayPut(out,context->WholeNumberToObject(n),4);
    context->ArrayPut(out,context->WholeNumberToObject(q.cost),5);
    return out;
 }catch(const std::exception&e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutineEntry beam_routines[]={REXX_TYPED_ROUTINE(SpearLexicalDecode,SpearLexicalDecode),REXX_TYPED_ROUTINE(SpearWordErrors,SpearWordErrors),REXX_LAST_ROUTINE()};
RexxPackageEntry spearlexical_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"spearlexical","0.1-dev4",NULL,NULL,beam_routines,NULL};
OOREXX_GET_PACKAGE(spearlexical)
