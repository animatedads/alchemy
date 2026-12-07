// Local PocketSphinx 5prealpha ABI (.so.3) caption-constrained phone alignment.
// Native numerical/media boundary; ooRexx owns corpus policy and training.
#include <oorexxapi.h>
#include <string>
#include <vector>
#include <sstream>
#include <cstdint>
#include <stdexcept>
#include <algorithm>
#include <set>
extern "C" {
struct cmd_ln_s; struct arg_s; struct ps_decoder_s; struct ps_seg_s;
using cmd_ln_t=cmd_ln_s; using arg_t=arg_s; using ps_decoder_t=ps_decoder_s; using ps_seg_t=ps_seg_s;
const arg_t* ps_args();
cmd_ln_t* cmd_ln_parse_r(cmd_ln_t*,const arg_t*,int,char**,int32_t);
int cmd_ln_free_r(cmd_ln_t*);
ps_decoder_t* ps_init(cmd_ln_t*);
int ps_free(ps_decoder_t*);
int ps_start_utt(ps_decoder_t*);
int ps_process_raw(ps_decoder_t*,const int16_t*,size_t,int,int);
int ps_end_utt(ps_decoder_t*);
ps_seg_t* ps_seg_iter(ps_decoder_t*);
ps_seg_t* ps_seg_next(ps_seg_t*);
const char* ps_seg_word(ps_seg_t*);
void ps_seg_frames(ps_seg_t*,int*,int*);
int ps_set_jsgf_string(ps_decoder_t*,const char*,const char*);
int ps_set_search(ps_decoder_t*,const char*);
}
namespace {
const std::set<std::string> inventory={"AA","AE","AH","AO","AW","AY","B","CH","D","DH","EH","ER","EY","F","G","HH","IH","IY","JH","K","L","M","N","NG","OW","OY","P","R","S","SH","T","TH","UH","UW","V","W","Y","Z","ZH"};
struct Decoder {
    cmd_ln_t* config=nullptr; ps_decoder_t* ps=nullptr;
    ~Decoder(){if(ps)ps_free(ps);if(config)cmd_ln_free_r(config);}
};
RexxArrayObject segments(RexxCallContext* c,ps_decoder_t* ps,const std::vector<int16_t>& samples){
    if(ps_start_utt(ps)<0||ps_process_raw(ps,samples.data(),samples.size(),0,1)<0||ps_end_utt(ps)<0)
        throw std::runtime_error("PocketSphinx decode failed");
    auto out=c->NewArray(0); size_t index=0;
    for(auto s=ps_seg_iter(ps);s;s=ps_seg_next(s)){
        auto label=ps_seg_word(s); if(!label)continue;
        int a,b;ps_seg_frames(s,&a,&b);
        if(a<0||b<a) continue;
        int st=a*10, en=std::min<int>((b+1)*10,samples.size()/16);
        if(en<=st)continue;
        std::string p=label;
        if(p.rfind("p_",0)==0)p=p.substr(2);
        if(p=="<sil>"||p=="<s>"||p=="</s>")p="SIL";
        if(!inventory.count(p)&&p!="SIL")continue;
        auto row=c->NewArray(3);
        c->ArrayPut(row,c->NewStringFromAsciiz(p.c_str()),1);
        c->ArrayPut(row,c->WholeNumberToObject(st),2);
        c->ArrayPut(row,c->WholeNumberToObject(en),3);
        c->ArrayPut(out,row,++index);
    }
    return out;
}
}
RexxRoutine4(RexxObjectPtr,SpearTeacherPhones,RexxStringObject,pcm,CSTRING,modelRoot,CSTRING,phoneDict,CSTRING,phoneSequence){
    try{
        size_t bytes=context->StringLength(pcm);
        if(bytes%2||bytes<16000||bytes>32*20000)throw std::runtime_error("Teacher expects 0.5-20 seconds mono S16LE");
        const auto* raw=reinterpret_cast<const unsigned char*>(context->StringData(pcm));
        std::vector<int16_t> audio(bytes/2);
        for(size_t i=0;i<audio.size();++i){
            uint16_t u=uint16_t(raw[2*i])|uint16_t(raw[2*i+1])<<8;
            audio[i]=static_cast<int16_t>(u);
        }
        std::istringstream words(phoneSequence);std::string p,grammar="#JSGF V1.0; grammar spear; public <utt> = ";
        size_t count=0;
        while(words>>p){
            if(!inventory.count(p)||++count>512)throw std::runtime_error("Invalid phone sequence");
            grammar+="p_"+p+" ";
        }
        if(!count)throw std::runtime_error("Empty phone sequence");
        grammar+=";";
        std::string root=modelRoot;
        std::vector<std::string> args={"spear","-hmm",root+"/en-us","-dict",phoneDict,
            "-allphone",root+"/en-us-phone.lm.bin","-allphone_ci","yes","-samprate","16000","-remove_silence","no","-logfn","/dev/null"};
        std::vector<char*> av;for(auto& a:args)av.push_back(a.data());
        Decoder d;d.config=cmd_ln_parse_r(nullptr,ps_args(),static_cast<int>(av.size()),av.data(),1);
        if(!d.config)throw std::runtime_error("PocketSphinx configuration failed");
        d.ps=ps_init(d.config);
        if(!d.ps)throw std::runtime_error("PocketSphinx initialization failed");
        auto unrestricted=segments(context,d.ps,audio);
        if(ps_set_jsgf_string(d.ps,"spear-forced",grammar.c_str())<0||ps_set_search(d.ps,"spear-forced")<0)
            throw std::runtime_error("Caption phone grammar failed");
        auto forced=segments(context,d.ps,audio);
        auto out=context->NewArray(2);
        context->ArrayPut(out,forced,1);context->ArrayPut(out,unrestricted,2);
        return out;
    }catch(const std::exception& e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
// Generic acoustic comparison on exactly the frozen training vocabulary.
// PCM only; no held-out captions enter this routine. One decoder per recording.
RexxRoutine5(RexxObjectPtr,SpearTeacherWordBatch,RexxStringObject,pcm,CSTRING,modelRoot,CSTRING,wordDict,CSTRING,grammarText,size_t,chunkMs){
 try{
    size_t bytes=context->StringLength(pcm);
    if(!bytes||bytes%2||bytes>32*1200000||chunkMs<1000||chunkMs>20000)
        throw std::runtime_error("Generic comparison bounds");
    if(std::string(grammarText).size()>1000000)throw std::runtime_error("Grammar bounds");
    std::string root=modelRoot;
    std::vector<std::string> args={"spear","-hmm",root+"/en-us","-dict",wordDict,
        "-allphone",root+"/en-us-phone.lm.bin","-allphone_ci","yes","-samprate","16000","-remove_silence","no","-logfn","/dev/null"};
    std::vector<char*> av;for(auto& a:args)av.push_back(a.data());
    Decoder d;d.config=cmd_ln_parse_r(nullptr,ps_args(),static_cast<int>(av.size()),av.data(),1);
    if(!d.config)throw std::runtime_error("Generic configuration failed");
    d.ps=ps_init(d.config);
    if(!d.ps)throw std::runtime_error("Generic decoder initialization failed");
    if(ps_set_jsgf_string(d.ps,"spear-generic",grammarText)<0||ps_set_search(d.ps,"spear-generic")<0)
        throw std::runtime_error("Generic word grammar failed");
    auto out=context->NewArray(0);
    const auto* raw=reinterpret_cast<const unsigned char*>(context->StringData(pcm));
    size_t length=bytes/2,step=chunkMs*16,index=0;
    for(size_t start=0;start<length;start+=step){
        size_t count=std::min(step,length-start);
        std::vector<int16_t> a(count);
        for(size_t j=0;j<count;++j){size_t k=2*(j+start);a[j]=static_cast<int16_t>(uint16_t(raw[k])|uint16_t(raw[k+1])<<8);}
        std::string text;
        bool ok=count>=400&&ps_start_utt(d.ps)>=0&&ps_process_raw(d.ps,a.data(),a.size(),0,1)>=0&&ps_end_utt(d.ps)>=0;
        if(ok)for(auto s=ps_seg_iter(d.ps);s;s=ps_seg_next(s)){
            const char* l=ps_seg_word(s);
            if(l&&std::string(l).rfind("w_",0)==0){if(!text.empty())text+=' ';text+=l;}
        }
        auto row=context->NewArray(4);
        context->ArrayPut(row,context->WholeNumberToObject(start/16),1);
        context->ArrayPut(row,context->WholeNumberToObject((start+count)/16),2);
        context->ArrayPut(row,context->NewStringFromAsciiz(ok?"OK":"REJECT"),3);
        context->ArrayPut(row,context->NewStringFromAsciiz(text.c_str()),4);
        context->ArrayPut(out,row,++index);
    }
    return out;
 }catch(const std::exception& e){context->RaiseException1(Rexx_Error_Invalid_argument_user_defined,context->NewStringFromAsciiz(e.what()));return NULLOBJECT;}
}
RexxRoutineEntry teacher_routines[]={REXX_TYPED_ROUTINE(SpearTeacherPhones,SpearTeacherPhones),REXX_TYPED_ROUTINE(SpearTeacherWordBatch,SpearTeacherWordBatch),REXX_LAST_ROUTINE()};
RexxPackageEntry spearteacher_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"spearteacher","0.1-dev4",NULL,NULL,teacher_routines,NULL};
OOREXX_GET_PACKAGE(spearteacher)
