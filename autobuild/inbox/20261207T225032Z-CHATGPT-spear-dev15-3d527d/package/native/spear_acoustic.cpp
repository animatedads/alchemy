// SPEAR native numerical kernels. ooRexx owns the model and decoder.
#include <oorexxapi.h>
#include <array>
#include <vector>
#include <complex>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <stdexcept>
#include <limits>

namespace {
constexpr size_t D=13, N=512, WINDOW=400, HOP=160, MEL=24;
constexpr double PI=3.14159265358979323846;
using Frame=std::array<double,D>;
using FFT=std::array<std::complex<double>,N>;
double hz2mel(double x){return 2595*std::log10(1+x/700);}
double mel2hz(double x){return 700*(std::pow(10,x/2595)-1);}
void fft(FFT& x){
    for(size_t i=1,j=0;i<N;++i){
        size_t bit=N>>1;
        for(;j&bit;bit>>=1) j^=bit;
        j^=bit;
        if(i<j) std::swap(x[i],x[j]);
    }
    for(size_t len=2;len<=N;len*=2){
        const auto w=std::polar(1.0,-2*PI/len);
        for(size_t i=0;i<N;i+=len){
            std::complex<double> p=1;
            for(size_t j=0;j<len/2;++j){
                auto u=x[i+j],v=p*x[i+j+len/2];
                x[i+j]=u+v; x[i+j+len/2]=u-v; p*=w;
            }
        }
    }
}
double sample(const unsigned char* p,size_t i){
    unsigned v=p[2*i]+256u*p[2*i+1];
    return (v>=32768?static_cast<int>(v)-65536:static_cast<int>(v))/32768.0;
}
struct Features {
    std::array<double,WINDOW> taper{};
    std::array<std::array<double,N/2+1>,MEL> mel{};
    std::array<std::array<double,MEL>,D> dct{};
    Features(){
        for(size_t j=0;j<WINDOW;++j) taper[j]=0.54-0.46*std::cos(2*PI*j/(WINDOW-1));
        double edges[MEL+2];
        for(size_t k=0;k<MEL+2;++k)
            edges[k]=mel2hz(hz2mel(80)+(hz2mel(7600)-hz2mel(80))*k/(MEL+1));
        for(size_t m=0;m<MEL;++m)
            for(size_t k=0;k<=N/2;++k){
                double f=16000.0*k/N;
                mel[m][k]=std::max(0.0,std::min((f-edges[m])/(edges[m+1]-edges[m]),
                    (edges[m+2]-f)/(edges[m+2]-edges[m+1])));
            }
        for(size_t d=0;d<D;++d)
            for(size_t m=0;m<MEL;++m)
                // Drop C0: reduce dependence on microphone gain.
                dct[d][m]=std::sqrt(2.0/MEL)*std::cos(PI*(d+1)*(m+0.5)/MEL);
    }
    Frame at(const unsigned char* p,size_t offset) const{
        FFT x{};
        for(size_t j=0;j<WINDOW;++j){
            double cur=sample(p,offset+j),prev=offset+j?sample(p,offset+j-1):0;
            x[j]=(cur-0.97*prev)*taper[j];
        }
        fft(x);
        std::array<double,MEL> band{};
        for(size_t m=0;m<MEL;++m){
            double e=0;
            for(size_t k=0;k<=N/2;++k) e+=mel[m][k]*std::norm(x[k]);
            band[m]=std::log(std::max(1e-10,e));
        }
        Frame f{};
        for(size_t d=0;d<D;++d) for(size_t m=0;m<MEL;++m) f[d]+=dct[d][m]*band[m];
        return f;
    }
};
RexxArrayObject makeFrame(RexxCallContext* c,const Frame& f){
    auto a=c->NewArray(D);
    for(size_t i=0;i<D;++i) c->ArrayPut(a,c->DoubleToObject(f[i]),i+1);
    return a;
}
Frame readFrame(RexxCallContext* c,RexxObjectPtr obj){
    if(!obj||!c->IsArray(obj)) throw std::runtime_error("expected numeric feature array");
    auto a=(RexxArrayObject)obj;
    if(c->ArraySize(a)!=D) throw std::runtime_error("wrong feature dimension");
    Frame f{};
    for(size_t i=0;i<D;++i){
        auto v=c->ArrayAt(a,i+1);
        if(!v||!c->ObjectToDouble(v,&f[i])||!std::isfinite(f[i])||std::fabs(f[i])>1e9)
            throw std::runtime_error("invalid feature value");
    }
    return f;
}
RexxObjectPtr fail(RexxCallContext* c,const char* e){
    c->RaiseException1(Rexx_Error_Invalid_argument_user_defined,c->NewStringFromAsciiz(e));
    return NULLOBJECT;
}
}
// PCM bytes: mono, signed little-endian 16-bit, 16000 Hz.
// Max one minute per call: bound allocation before entering the kernel.
RexxRoutine1(RexxObjectPtr, SpearFeatures, RexxStringObject, pcm){
    try{
        size_t len=context->StringLength(pcm);
        if(len%2 || len<2*WINDOW || len>2*16000*60) return fail(context,"PCM must contain 25 ms to 60 s S16LE mono samples");
        size_t n=(len/2-WINDOW)/HOP+1;
        auto out=context->NewArray(n);
        static const Features extract;
        auto p=reinterpret_cast<const unsigned char*>(context->StringData(pcm));
        for(size_t i=0;i<n;++i) context->ArrayPut(out,makeFrame(context,extract.at(p,i*HOP)),i+1);
        return out;
    } catch(const std::exception& e){return fail(context,e.what());}
}
// Welford sufficient statistics: count, mean vector, M2 vector.
RexxRoutine1(RexxObjectPtr, SpearMoments, RexxArrayObject, frames){
    try{
        size_t n=context->ArraySize(frames);
        if(!n) return fail(context,"empty feature batch");
        Frame mean{},m2{};
        for(size_t i=1;i<=n;++i){
            auto f=readFrame(context,context->ArrayAt(frames,i));
            for(size_t j=0;j<D;++j){double d=f[j]-mean[j];mean[j]+=d/i;m2[j]+=d*(f[j]-mean[j]);}
        }
        auto a=context->NewArray(3);
        context->ArrayPut(a,context->WholeNumberToObject(n),1);
        context->ArrayPut(a,makeFrame(context,mean),2);
        context->ArrayPut(a,makeFrame(context,m2),3);
        return a;
    } catch(const std::exception& e){return fail(context,e.what());}
}
// Diagonal Gaussian negative log-likelihood, omitting the common constant.
RexxRoutine3(RexxObjectPtr, SpearCosts, RexxArrayObject, frames, RexxArrayObject, means, RexxArrayObject, variances){
    try{
        auto mu=readFrame(context,means),va=readFrame(context,variances);
        double logv=0;
        for(double v:va){if(v<=0) return fail(context,"nonpositive variance");logv+=std::log(v);}
        size_t n=context->ArraySize(frames);
        auto out=context->NewArray(n);
        for(size_t i=1;i<=n;++i){
            auto f=readFrame(context,context->ArrayAt(frames,i));
            double q=logv;
            for(size_t j=0;j<D;++j){double d=f[j]-mu[j];q+=d*d/va[j];}
            context->ArrayPut(out,context->DoubleToObject(q*0.5),i);
        }
        return out;
    } catch(const std::exception& e){return fail(context,e.what());}
}
// Equal-phone-prior marginal acoustic cost; no transcript, identity or
// lexicon sequence is used. Stable logsumexp of diagonal Gaussian costs.
// The common Gaussian constant (13/2 log(2*pi)) is omitted, as in SpearCosts.
RexxRoutine2(RexxObjectPtr, SpearProfileCost, RexxArrayObject, frames, RexxArrayObject, phones){
    try {
        size_t n=context->ArraySize(frames), q=context->ArraySize(phones);
        if(!n||n>256||!q||q>256) return fail(context,"Profile scoring envelope exceeded");
        struct Phone {Frame mean,inv;double logv;};
        std::vector<Phone> models; models.reserve(q);
        for(size_t j=1;j<=q;++j){
            auto obj=context->ArrayAt(phones,j);
            if(!obj||!context->IsArray(obj)||context->ArraySize((RexxArrayObject)obj)!=2)
                return fail(context,"Malformed phone parameters");
            auto a=(RexxArrayObject)obj;
            auto mean=readFrame(context,context->ArrayAt(a,1)),var=readFrame(context,context->ArrayAt(a,2));
            Phone p{mean,{},0};
            for(size_t k=0;k<D;++k){
                if(var[k]<0.5) return fail(context,"Profile variance below floor");
                p.inv[k]=1/var[k];p.logv+=std::log(var[k]);
            }
            models.push_back(p);
        }
        std::vector<double> costs(q);
        double total=0;
        for(size_t i=1;i<=n;++i){
            auto f=readFrame(context,context->ArrayAt(frames,i));
            double low=std::numeric_limits<double>::infinity();
            for(size_t j=0;j<q;++j){
                auto& p=models[j]; double v=p.logv;
                for(size_t k=0;k<D;++k){double d=f[k]-p.mean[k];v+=d*d*p.inv[k];}
                costs[j]=0.5*v;low=std::min(low,costs[j]);
            }
            double mass=0;for(double v:costs) mass+=std::exp(low-v);
            total+=low-std::log(mass)+std::log(double(q));
        }
        return context->DoubleToObject(total/double(n));
    } catch(const std::exception& e){return fail(context,e.what());}
}
RexxRoutineEntry spear_routines[]={
    REXX_TYPED_ROUTINE(SpearFeatures,SpearFeatures),
    REXX_TYPED_ROUTINE(SpearMoments,SpearMoments),
    REXX_TYPED_ROUTINE(SpearCosts,SpearCosts),
    REXX_TYPED_ROUTINE(SpearProfileCost,SpearProfileCost),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry spearacoustic_package_entry={
    STANDARD_PACKAGE_HEADER
    REXX_INTERPRETER_5_0_0,
    "spearacoustic","0.1-dev3",NULL,NULL,spear_routines,NULL
};
OOREXX_GET_PACKAGE(spearacoustic)
