// Logical path adapter, using the genuine upstream FileNameBuffer API.
// No process environment, working-directory state, or host filesystem.
#include <unistd.h>
#include "FileNameBuffer.hpp"
#include "ResourceFiles.hpp"
namespace {
constexpr size_t limit=1023;
// Normalise only virtual root and '.' separators. No parent traversal.
bool canonical(const char *name, char (&out)[limit+1]) {
    if(!name)return false;
    size_t n=0,total=0;
    while(*name){
        if(*name=='/'){++name;if(++total>limit)return false;continue;}
        const char *p=name;size_t k=0;
        while(*name&&*name!='/'){
            unsigned char c=static_cast<unsigned char>(*name++);
            if(c<32||c==127||c==':'||c=='\\'||c=='~'||++total>limit)return false;
            ++k;
        }
        if(k==1&&p[0]=='.')continue;
        if(k==2&&p[0]=='.'&&p[1]=='.')return false;
        if(n)out[n++]='/';
        for(size_t i=0;i<k;++i)out[n++]=p[i];
    }
    out[n]=0;return n!=0;
}
bool exists(const char *n){size_t len;return umi::resource_length(n,len);}
bool candidate(const char *prefix,size_t p,const char *name,const char *ext,bool lower,FileNameBuffer &result){
    char raw[limit+1],key[limit+1];size_t n=0;
    if(p>limit)return false;
    for(size_t i=0;i<p;++i)raw[n++]=prefix[i];
    if(n&&raw[n-1]!='/'){if(n==limit)return false;raw[n++]='/';}
    for(size_t i=0;name[i];++i){if(n==limit)return false;char c=name[i];if(lower&&c>='A'&&c<='Z')c=char(c+('a'-'A'));raw[n++]=c;}
    if(ext)for(size_t i=0;ext[i];++i){if(n==limit)return false;raw[n++]=ext[i];}
    raw[n]=0;
    if(!canonical(raw,key)||!exists(key))return false;
    result=key;return true;
}
bool search(const char *name,const char *path,const char *extension,bool lower,FileNameBuffer &result){
    if(!name||!*name)return false;
    if(*name=='/'||!path||!*path)return candidate(nullptr,0,name,extension,lower,result);
    // Bounded, ordered logical prefixes. Empty path segment denotes virtual root.
    size_t total=0;
    for(const char *p=path;;){
        size_t k=0;while(p[k]&&p[k]!=':'){if(++total>limit)return false;++k;}
        if(candidate(p,k,name,extension,lower,result))return true;
        if(!p[k])return false;
        if(++total>limit)return false;
        p+=k+1;
    }
}
}
void SysFileSystem::qualifyStreamName(const char *name,FileNameBuffer &result){char key[limit+1];if(canonical(name,key))result=key;else result.empty();}
bool SysFileSystem::normalizePathName(const char *name,FileNameBuffer &result){char key[limit+1];if(!canonical(name,key)){result.empty();return false;}result=key;return true;}
bool SysFileSystem::canonicalizeName(FileNameBuffer &result){return normalizePathName(result,result);}
bool SysFileSystem::checkCurrentFile(const char *name,FileNameBuffer &result){return searchPath(name,nullptr,result);}
bool SysFileSystem::searchPath(const char *name,const char *path,FileNameBuffer &result){
    FileNameBuffer resolved;bool found=search(name,path,nullptr,false,resolved);result=resolved;return found;
}
bool SysFileSystem::primitiveSearchName(const char *name,const char *path,const char *ext,FileNameBuffer &result){
    FileNameBuffer resolved;bool found=search(name,path,ext,false,resolved)||search(name,path,ext,true,resolved);result=resolved;return found;
}
bool SysFileSystem::searchName(const char *name,const char *path,const char *ext,FileNameBuffer &result){return primitiveSearchName(name,path,ext,result);}
bool SysFileSystem::getCurrentDirectory(FileNameBuffer &result){result="/";return true;}
bool SysFileSystem::setCurrentDirectory(const char *name){return name&&strcmp(name,"/")==0;}
int SysFileSystem::getRoots(FileNameBuffer &result){result="/";return 1;}
bool SysFileSystem::getTemporaryPath(FileNameBuffer &result){result.empty();return false;}
bool SysFileSystem::resolveTilde(FileNameBuffer &result){result.empty();return false;}
