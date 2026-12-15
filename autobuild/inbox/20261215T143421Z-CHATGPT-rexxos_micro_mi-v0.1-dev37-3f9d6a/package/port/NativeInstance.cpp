// Native platform instance and external routine dispatch for r13938.
#include "RexxCore.h"
#include "Activity.hpp"
#include "ActivityManager.hpp"
#include "RexxActivation.hpp"
#include "InterpreterInstance.hpp"
#include "SystemInterpreter.hpp"
#include "StringClass.hpp"
#include "ArrayClass.hpp"
#include "IntegerClass.hpp"
#include "BufferClass.hpp"
#include "PackageManager.hpp"
#include "ProtectedObject.hpp"
#include "NativeLifecycle.hpp"
#include "NativeInstance.hpp"
#include "FileNameBuffer.hpp"
#include "RexxInternalApis.h"

void SysInterpreterInstance::initialize(InterpreterInstance *i,RexxOption *) {
    instance=i;
    FileNameBuffer trace;
    externalTraceEnabled=SystemInterpreter::getEnvironmentVariable("RXTRACE",trace)&&
        Utilities::strCaselessCompare(trace,"ON")==0;
    addSearchExtension(".REX");addSearchExtension(".rex");
}
void SysInterpreterInstance::addSearchExtension(const char *name) {
    RexxString *ext=new_string(name);
    if(!instance->searchExtensions->hasItem(ext))instance->searchExtensions->append(ext);
}
void SysInterpreterInstance::terminate(){instance=nullptr;externalTraceEnabled=false;}
void SysInterpreterInstance::setupProgram(RexxActivation *activation){if(externalTraceEnabled)activation->enableExternalTrace();}
// No platform shell environments. Common instance option handlers remain available.
void SysInterpreterInstance::registerCommandHandlers(InterpreterInstance *){}
RexxString *SystemInterpreter::getDefaultAddressName(){return new_string("UMI");}
void SystemInterpreter::validateAddressName(RexxString *name){
    constexpr size_t limit=250;
    if(name->getLength()>limit)reportException(Error_Environment_name_name,limit,name);
}
// No local host account, and no invented authenticated job principal.
RexxString *SystemInterpreter::getUserid(){return new_string("");}
bool SystemInterpreter::invokeExternalFunction(RexxActivation *activation,Activity *activity,RexxString *target,RexxObject **args,size_t count,RexxString *calltype,ProtectedObject &result){
    return umi::resolve_external(
        [&]{return activation->callMacroSpaceFunction(target,args,count,calltype,RXMACRO_SEARCH_BEFORE,result);},
        [&]{return PackageManager::callNativeRoutine(activity,target,args,count,result);},
        [&]{return activation->callExternalRexx(target,args,count,calltype,result);},
        [&]{return activation->callMacroSpaceFunction(target,args,count,calltype,RXMACRO_SEARCH_AFTER,result);});
}
RexxObject *SystemInterpreter::buildEnvlist(){
    BufferClass *b=new_buffer(umi::environment_snapshot_size);
    if(!umi::save_environment(b->getData(),umi::environment_snapshot_size))return OREF_NULL;
    return b;
}
RexxObject *SystemInterpreter::pushEnvironment(RexxActivation *context){
    RexxObject *saved=buildEnvlist();
    if(saved==OREF_NULL)return TheFalseObject;
    ProtectedObject hold(saved);
    context->pushEnvironment(saved);return TheTrueObject;
}
RexxObject *SystemInterpreter::popEnvironment(RexxActivation *context){
    RexxObject *saved=context->popEnvironment();
    if(saved==TheNilObject)return TheFalseObject;
    auto *b=static_cast<BufferClass *>(saved);
    if(b->getDataLength()!=umi::environment_snapshot_size)return TheFalseObject;
    restoreEnvironment(b->getData());return TheTrueObject;
}
void SystemInterpreter::restoreEnvironment(void *saved){
    if(!umi::restore_environment(saved,umi::environment_snapshot_size))__builtin_trap();
}
