// Native transient macrospace. Translation uses the real interpreter API;
// only source in the immutable native resource catalog can be added.
#include "rexx.h"
#include "oorexxapi.h"
#include "RexxInternalApis.h"
#include "SysFile.hpp"
#include "MemoryPort.hpp"
namespace {
constexpr size_t max_macros=32,max_bytes=1024*1024,max_name=255;
struct Macro {char name[max_name+1]; RXSTRING image; unsigned short position;};
Macro macros[max_macros]{}; bool translating=false;
char upper(char c){return c>='a'&&c<='z'?char(c-'a'+'A'):c;}
bool valid(const char *s){if(!s||!*s)return false;for(size_t i=0;i<=max_name;++i){if(!s[i])return true;if(static_cast<unsigned char>(s[i])<=32||static_cast<unsigned char>(s[i])>=127)return false;}return false;}
bool same(const char *a,const char *b){if(!a||!b)return false;while(*a&&upper(*a)==upper(*b)){++a;++b;}return upper(*a)==upper(*b);}
Macro *find(const char *name){for(auto &m:macros)if(m.image.strptr&&same(name,m.name))return &m;return nullptr;}
bool position_ok(size_t p){return p==RXMACRO_SEARCH_BEFORE||p==RXMACRO_SEARCH_AFTER;}
void release(void *p){if(!umi::release_memory(p))__builtin_trap();}
void clear(Macro &m){release(m.image.strptr);m={};}
// Prevent another cooperative activity or recursive translation from changing
// the catalog while the compiler is executing. Read-only queries remain valid.
struct Translation { Translation(){translating=true;} ~Translation(){translating=false;} };
struct Source {char *p; ~Source(){release(p);} };
struct Image {RXSTRING value{}; ~Image(){release(value.strptr);} };
}
RexxReturnCode REXXENTRY RexxAddMacro(const char *name,const char *file,size_t pos){
    if(!position_ok(pos))return RXMACRO_INVALID_POSITION;
    if(!valid(name)||!file)return RXMACRO_SOURCE_NOT_FOUND;
    if(translating)return RXMACRO_NOT_INIT;
    Macro *m=find(name);if(!m)for(auto &x:macros)if(!x.image.strptr){m=&x;break;}
    if(!m)return RXMACRO_NO_STORAGE;
    SysFile f;if(!f.open(file,RX_O_RDONLY,0,RX_SH_DENYRW))return RXMACRO_SOURCE_NOT_FOUND;
    int64_t size=0;if(!f.getSize(size)||size<=0)return RXMACRO_FILE_ERROR;
    if(size>int64_t(max_bytes))return RXMACRO_NO_STORAGE;
    Source source{static_cast<char*>(umi::allocate_result(size_t(size)))};if(!source.p)return RXMACRO_NO_STORAGE;
    size_t got=0;if(!f.read(source.p,size_t(size),got)||got!=size_t(size))return RXMACRO_FILE_ERROR;f.close();
    Translation lock;Image image;
    CONSTRXSTRING input{size_t(size),source.p};
    if(RexxTranslateInstoreProgram(file,&input,&image.value)!=0||!image.value.strptr||!image.value.strlength)return RXMACRO_SOURCE_NOT_FOUND;
    if(image.value.strlength>max_bytes)return RXMACRO_NO_STORAGE;
    clear(*m);size_t i=0;do{m->name[i]=name[i];}while(name[i++]);m->image=image.value;image.value={};m->position=static_cast<unsigned short>(pos);return RXMACRO_OK;
}
RexxReturnCode REXXENTRY RexxDropMacro(const char *name){if(translating)return RXMACRO_NOT_INIT;auto m=find(name);if(!m)return RXMACRO_NOT_FOUND;clear(*m);return RXMACRO_OK;}
RexxReturnCode REXXENTRY RexxClearMacroSpace(){if(translating)return RXMACRO_NOT_INIT;for(auto &m:macros)clear(m);return RXMACRO_OK;}
RexxReturnCode REXXENTRY RexxQueryMacro(const char *name,unsigned short *pos){if(!pos)return RXMACRO_NOT_FOUND;auto m=find(name);*pos=m?m->position:0;return m?RXMACRO_OK:RXMACRO_NOT_FOUND;}
RexxReturnCode REXXENTRY RexxReorderMacro(const char *name,size_t pos){if(translating)return RXMACRO_NOT_INIT;if(!position_ok(pos))return RXMACRO_INVALID_POSITION;auto m=find(name);if(!m)return RXMACRO_NOT_FOUND;m->position=static_cast<unsigned short>(pos);return RXMACRO_OK;}
RexxReturnCode REXXENTRY RexxResolveMacroFunction(const char *name,PRXSTRING out){auto m=find(name);if(!out||!m)return RXMACRO_NOT_FOUND;size_t n=m->image.strlength;char *p=out->strptr;if(!p||out->strlength<=n){p=static_cast<char*>(umi::allocate_result(n));if(!p)return RXMACRO_NO_STORAGE;}for(size_t i=0;i<n;++i)p[i]=m->image.strptr[i];out->strptr=p;out->strlength=n;return RXMACRO_OK;}
// Persistence belongs to the parent. Do not silently implement a different
// macrospace serialization format or pretend an external write succeeded.
RexxReturnCode REXXENTRY RexxSaveMacroSpace(size_t,const char **,const char *){return RXMACRO_FILE_ERROR;}
RexxReturnCode REXXENTRY RexxLoadMacroSpace(size_t,const char **,const char *){return RXMACRO_FILE_ERROR;}
