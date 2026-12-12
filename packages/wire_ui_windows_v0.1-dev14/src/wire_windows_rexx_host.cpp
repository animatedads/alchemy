#include "wire_windows_rexx_host.h"
#ifdef _WIN32
#include <windows.h>
#endif
#include <oorexxapi.h>
#include <filesystem>
#include <vector>
struct WireWindowsRexxHost::State { RexxInstance *instance{}; RexxThreadContext *thread{}; std::filesystem::path bootstrap; };
WireWindowsRexxHost::WireWindowsRexxHost():state_(new State){}
WireWindowsRexxHost::~WireWindowsRexxHost(){ if(state_){ if(state_->instance) state_->instance->Terminate(); delete state_; } }
static std::string narrowPath(const std::filesystem::path &p){ return p.u8string(); }
bool WireWindowsRexxHost::start(const std::wstring &applicationDir,std::string &error,bool estateQualification){
  auto base=std::filesystem::path(applicationDir); state_->bootstrap=base/L"rexx"/(estateQualification?L"WireWindowsEstateBootstrap.rex":L"WireWindowsBootstrap.rex");
  auto rexxDir=base/L"rexx"; auto runtimeBin=base/L"runtime"/L"oorexx"/L"bin";
  if(!std::filesystem::exists(state_->bootstrap)){error="selected Wire bootstrap missing";return false;}
#ifdef _WIN32
  if(!SetDllDirectoryW(runtimeBin.c_str())){error="private ooRexx runtime directory unavailable";return false;}
#endif
  std::string path=narrowPath(rexxDir);
  if(estateQualification){
    for(const auto* dep:{L"wire_ui_server_v0.17",L"alchemy_objects_v0.8",L"oorexx_crypto_v0.8.6"}){
      auto src=base/L"dependencies"/dep/L"src";
      if(!std::filesystem::is_directory(src)){error="pinned estate dependency missing: "+narrowPath(src);return false;}
#ifdef _WIN32
      path+=";";
#else
      path+=":";
#endif
      path+=narrowPath(src);
    }
  }
  RexxOption options[2]{}; options[0].optionName=EXTERNAL_CALL_PATH; options[0].option=path.c_str(); options[1].optionName=nullptr;
  if(RexxCreateInterpreter(&state_->instance,&state_->thread,options)==0){error="RexxCreateInterpreter failed";return false;}
  return true;
}
bool WireWindowsRexxHost::dispatch(const char *source,const char *trigger,const char *detailKey,const char *detailValue,uint64_t renderedRevision,std::string &result,std::string &error){
  if(!state_->thread){error="ooRexx host not started";return false;}
  auto* thread=state_->thread;
  RexxArrayObject args=thread->NewArray(5);
  std::string revision=std::to_string(renderedRevision);
  const char* values[]={source,trigger,detailKey,detailValue,revision.c_str()};
  for(size_t i=0;i<5;++i){
    auto value=thread->String(values[i]?values[i]:"");
    thread->ArrayPut(args,value,i+1);thread->ReleaseLocalReference(value);
  }
  std::string program=narrowPath(state_->bootstrap);
  RexxObjectPtr value=thread->CallProgram(program.c_str(),args);
  thread->ReleaseLocalReference(args);
  if(thread->CheckCondition()){
    RexxCondition condition{};
    thread->DecodeConditionInfo(thread->GetConditionInfo(),&condition);
    error="ooRexx dispatch condition "+std::to_string(condition.code)+" at line "+std::to_string(condition.position);
    thread->ClearCondition();return false;
  }
  if(value==NULLOBJECT){result.clear();return true;}
  auto string=thread->ObjectToString(value);
  if(thread->CheckCondition()||string==NULLOBJECT){thread->ClearCondition();error="ooRexx result conversion failed";return false;}
  result.assign(thread->StringData(string),thread->StringLength(string));
  if(string!=value)thread->ReleaseLocalReference(string);
  thread->ReleaseLocalReference(value);
  return true;
}
