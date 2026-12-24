// Logical slot enumeration. Exact upstream iterator ABI, no opendir/readdir/stat.
#include <unistd.h>
#include <stdlib.h>
#include <new>
#if !__STDC_HOSTED__
extern "C" void *malloc(size_t) noexcept;
extern "C" void free(void *) noexcept;
#endif
#include <stdint.h>
#include "FileNameBuffer.hpp"
#include "ResourceFiles.hpp"
namespace {
constexpr size_t maxName=1023;
struct State { char prefix[maxName+1], pattern[maxName+1], pending[maxName+1]; size_t prefixLen,cursor;unsigned epoch;bool all; };
char fold(char c,bool lower){return lower&&c>='A'&&c<='Z'?char(c+32):c;}
// Bounded simple glob, no recursive wildcard or bracket expressions.
bool match(const char *p,const char *s,bool lower){
    const char *star=nullptr,*retry=nullptr;
    while(*s){
        if(*p=='?'||(*p&&*p!='*'&&fold(*p,lower)==fold(*s,lower))){++p;++s;}
        else if(*p=='*'){star=p++;retry=s;}
        else if(star){p=star+1;s=++retry;}
        else return false;
    }
    while(*p=='*')++p;
    return !*p;
}
bool copyBounded(char *out,const char *in){size_t i=0;while(in[i]){if(i==maxName)return false;out[i]=in[i];++i;}out[i]=0;return true;}
bool prefix(State &s,const char *path){
    if(!path)return false;
    size_t total=0,n=0;
    while(*path){
        if(*path=='/'){++path;if(++total>maxName)return false;continue;}
        const char *begin=path;size_t k=0;
        while(*path&&*path!='/'){
            unsigned char c=static_cast<unsigned char>(*path++);
            if(c<32||c==127||c==':'||c=='\\'||c=='~'||++total>maxName)return false;
            ++k;
        }
        if(k==1&&begin[0]=='.')continue;
        if(k==2&&begin[0]=='.'&&begin[1]=='.')return false;
        if(n+k+1>maxName)return false;
        for(size_t i=0;i<k;++i)s.prefix[n++]=begin[i];
        s.prefix[n++]='/';
    }
    s.prefix[n]=0;s.prefixLen=n;return true;
}
// Derive just the immediate component. No actual directory objects are created.
bool child(const State &s,const char *name,const char *&part,size_t &len,bool &dir){
    if(!name)return false;
    for(size_t i=0;i<s.prefixLen;++i)if(!name[i]||name[i]!=s.prefix[i])return false;
    part=name+s.prefixLen;len=0;
    while(part[len]&&part[len]!='/'){if(len==maxName)return false;++len;}
    dir=part[len]=='/';
    return len&&!(len==1&&part[0]=='.')&&!(len==2&&part[0]=='.'&&part[1]=='.');
}
}
SysFileIterator::SysFileIterator(const char *path,const char *pattern,FileNameBuffer &,bool c)
    : completed(true),directory(nullptr),entry(nullptr),findFileData{},handle(nullptr),caseLess(c),patternSpec(nullptr){
    void *raw=malloc(sizeof(State));if(!raw)return;auto *s=new(raw) State;
    s->epoch=umi::resource_epoch();s->cursor=0;s->all=!pattern;
    if(!prefix(*s,path)||(pattern&&!copyBounded(s->pattern,pattern))){free(s);return;}
    handle=reinterpret_cast<DIR *>(s);findNextEntry();
}
SysFileIterator::~SysFileIterator(){close();}
void SysFileIterator::close(){if(handle)free(reinterpret_cast<State *>(handle));handle=nullptr;completed=true;}
bool SysFileIterator::hasNext(){if(handle&&reinterpret_cast<State *>(handle)->epoch!=umi::resource_epoch())close();return !completed;}
void SysFileIterator::next(FileNameBuffer &buffer,FileAttributes &a){
    a.findFileData={};
    if(!hasNext()){buffer.empty();return;}
    buffer=reinterpret_cast<State *>(handle)->pending;a.findFileData=findFileData;findNextEntry();
}
void SysFileIterator::findNextEntry(){
    if(!handle){completed=true;return;}
    auto &s=*reinterpret_cast<State *>(handle);
    if(s.epoch!=umi::resource_epoch()){close();return;}
    while(s.cursor<umi::resource_index_limit){
        size_t index=s.cursor++,length,len;bool writable,dir;const char *name,*part;
        if(!umi::resource_at(index,name,length,writable)||!child(s,name,part,len,dir))continue;
        for(size_t i=0;i<len;++i)s.pending[i]=part[i];
        s.pending[len]=0;
        if(dir){
            // An exact file wins over any implied directory of the same name.
            char key[maxName+1];if(s.prefixLen+len>maxName)continue;
            for(size_t i=0;i<s.prefixLen;++i)key[i]=s.prefix[i];
            for(size_t i=0;i<=len;++i)key[s.prefixLen+i]=s.pending[i];
            size_t ignored;if(umi::resource_length(key,ignored))continue;
            bool duplicate=false;
            for(size_t i=0;i<index;++i){const char *other,*p;size_t l,k;bool w,d;
                if(umi::resource_at(i,other,l,w)&&child(s,other,p,k,d)&&d&&k==len&&memcmp(p,part,len)==0){duplicate=true;break;}}
            if(duplicate)continue;
        }
        if(!s.all&&!match(s.pattern,s.pending,caseLess))continue;
        findFileData={};findFileData.st_mode=dir?(S_IFDIR|0555):(S_IFREG|(writable?0600:0444));
        findFileData.st_size=dir?0:static_cast<decltype(findFileData.st_size)>(length);
        completed=false;return;
    }
    close();
}
