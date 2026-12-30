// Native platform hooks, not a replacement for the common Interpreter lifecycle.
#include "RexxCore.h"
#include "SystemInterpreter.hpp"
#include "FileNameBuffer.hpp"
#include "SysProcess.hpp"
#include "NativeLifecycle.hpp"
#include <errno.h>
namespace {
struct Variable { char name[umi::environment_name_max+1]; char value[umi::environment_value_max+1]; };
Variable vars[umi::environment_slots]{};
// Names are case-sensitive and cannot contain '='; all other printable ASCII is allowed.
bool valid_name(const char *s) noexcept {
    if(!s||!*s)return false;
    for(unsigned i=0;i<=umi::environment_name_max;++i){
        unsigned char c=static_cast<unsigned char>(s[i]);
        if(!c)return true;
        if(c<32||c>=127||c=='=')return false;
    }
    return false;
}
Variable *find(const char *s) noexcept {
    for(auto &v:vars)if(v.name[0]&&strcmp(v.name,s)==0)return &v;
    return nullptr;
}
void clear(Variable &v) noexcept {memset(&v,0,sizeof v);}
}
void umi::reset_environment() noexcept { for(auto &v:vars)clear(v); }
void SystemInterpreter::startInterpreter(){umi::reset_environment();}
void SystemInterpreter::terminateInterpreter(){umi::reset_environment();}
// No platform-owned Rexx object roots: common interpreter GC remains in charge.
void SystemInterpreter::live(size_t){}
void SystemInterpreter::liveGeneral(MarkReason){}
const char *SystemInterpreter::getPlatformName(){return "REXXOS-UMI";}
bool SystemInterpreter::getEnvironmentVariable(const char *name,FileNameBuffer &buffer){
    auto *v=valid_name(name)?find(name):nullptr;
    buffer=v?v->value:"";return v!=nullptr;
}
void SystemInterpreter::setEnvironmentVariable(const char *name,const char *value){
    if(!valid_name(name)){errno=EINVAL;return;}
    Variable *v=find(name);
    if(!value){if(v)clear(*v);errno=0;return;}
    unsigned n=0;while(n<=umi::environment_value_max&&value[n])++n;
    if(n>umi::environment_value_max){errno=E2BIG;return;}
    if(!v)for(auto &slot:vars)if(!slot.name[0]){v=&slot;break;}
    if(!v){errno=ENOSPC;return;}
    // Copy before publication. No allocation or cooperative yield in this operation.
    clear(*v);memcpy(v->name,name,strlen(name)+1);memcpy(v->value,value,n+1);errno=0;
}
// Upstream common VALUE handles ENVIRONMENT; no additional platform selectors.
bool SystemInterpreter::valueFunction(RexxString *,RexxObject *,RexxString *,ProtectedObject &){return false;}
// Native interpreter is a provisioned image, not a filesystem executable/library.
const char *SysProcess::getExecutableFullPath(){return nullptr;}
const char *SysProcess::getLibraryLocation(){return nullptr;}
// Headless language processor has no speaker. No host or external effect.
void SysProcess::beep(int,int){}

static_assert(sizeof vars==umi::environment_snapshot_size,"snapshot layout");
bool umi::save_environment(void *out,size_t size) noexcept {
 if(!out||size!=sizeof vars)return false;
 memcpy(out,vars,sizeof vars);return true;
}
bool umi::restore_environment(const void *in,size_t size) noexcept {
 if(!in||size!=sizeof vars)return false;
 Variable saved[environment_slots];memcpy(saved,in,sizeof saved);
 for(unsigned i=0;i<environment_slots;++i){
  auto &v=saved[i];
  if(!memchr(v.name,0,sizeof v.name)||!memchr(v.value,0,sizeof v.value))return false;
  if(!v.name[0]){if(v.value[0])return false;continue;}
  if(!valid_name(v.name))return false;
  for(unsigned j=0;j<i;++j)if(!strcmp(v.name,saved[j].name))return false;
 }
 memcpy(vars,saved,sizeof vars);return true;
}
