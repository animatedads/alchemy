#include "rexx.h"
#include "oorexxapi.h"
#include "RexxInternalApis.h"
#include "SysLibrary.hpp"
#include "LocalRegistrationNative.hpp"
namespace {
constexpr size_t max_names=64, max_name=255;
struct Function { char name[max_name+1]; REXXPFN entry; };
Function functions[max_names]{};
const umi::NamedCallback *callbacks=nullptr; size_t callback_count=0; bool bound=false;
char upper(char c){return c>='a'&&c<='z'?char(c-'a'+'A'):c;}
bool same(const char *a,const char *b){if(!a||!b)return false;while(*a&&upper(*a)==upper(*b)){++a;++b;}return upper(*a)==upper(*b);}
bool valid(const char *s){if(!s||!*s)return false;for(size_t i=0;i<=max_name;++i){if(!s[i])return true;if(static_cast<unsigned char>(s[i])<=32||static_cast<unsigned char>(s[i])>=127)return false;}return false;}
Function *find(const char *name){for(auto &f:functions)if(f.entry&&same(f.name,name))return &f;return nullptr;}
int resolve(umi::CallbackKind kind,const char *name,REXXPFN *entry){if(!entry)return RXSUBCOM_BADENTRY;*entry=nullptr;if(!valid(name))return RXSUBCOM_NOTREG;for(size_t i=0;i<callback_count;++i)if(callbacks[i].kind==kind&&same(callbacks[i].name,name)){*entry=callbacks[i].entry;return 0;}return RXSUBCOM_NOTREG;}
}
namespace umi {
bool bind_callbacks(const NamedCallback *c,size_t n){if(bound||n>max_names||(n&&!c))return false;for(size_t i=0;i<n;++i){if(!valid(c[i].name)||!c[i].entry||(c[i].kind!=CallbackKind::Exit&&c[i].kind!=CallbackKind::Subcom))return false;for(size_t j=0;j<i;++j)if(c[i].kind==c[j].kind&&same(c[i].name,c[j].name))return false;}callbacks=c;callback_count=n;bound=true;return true;}
}
RexxReturnCode REXXENTRY RexxRegisterFunctionDll(const char *name,const char *module,const char *procedure){if(!valid(name)||!valid(module)||!valid(procedure))return RXFUNC_BADTYPE;if(find(name))return RXFUNC_DEFINED;SysLibrary lib;if(!lib.load(module))return RXFUNC_MODNOTFND;auto entry=lib.getProcedure(procedure);lib.unload();if(!entry)return RXFUNC_ENTNOTFND;for(auto &f:functions)if(!f.entry){size_t i=0;do{f.name[i]=name[i];}while(name[i++]);f.entry=entry;return RXFUNC_OK;}return RXFUNC_NOMEM;}
RexxReturnCode REXXENTRY RexxDeregisterFunction(const char *name){auto f=find(name);if(!f)return RXFUNC_NOTREG;*f={};return RXFUNC_OK;}
RexxReturnCode REXXENTRY RexxQueryFunction(const char *name){return find(name)?RXFUNC_OK:RXFUNC_NOTREG;}
int REXXENTRY RexxResolveRoutine(const char *name,REXXPFN *entry){if(!entry)return RXFUNC_BADTYPE;auto f=find(name);*entry=f?f->entry:nullptr;return f?RXFUNC_OK:RXFUNC_NOTREG;}
int REXXENTRY RexxResolveExit(const char *name,REXXPFN *entry){return resolve(umi::CallbackKind::Exit,name,entry);}
RexxReturnCode REXXENTRY RexxResolveSubcom(const char *name,REXXPFN *entry){return resolve(umi::CallbackKind::Subcom,name,entry);}
