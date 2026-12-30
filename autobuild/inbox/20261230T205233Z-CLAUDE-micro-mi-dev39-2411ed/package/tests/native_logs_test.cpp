#include "SysFile.hpp"
#include "ResourceFiles.hpp"
#include "LogSlots.hpp"
#include <stdio.h>
namespace {
unsigned char workspace[32];
int check(){using namespace umi;
 LogView v{}; if(view_log(LogSlot::RuntimeEvents,v)||begin_log_attempt(1)||!init_log_slots(77)||init_log_slots(78))return 1;
 WorkSlot w[]={ {"work/test",workspace,sizeof workspace,0,true} };
 if(!bind_resources(nullptr,0,log_console_sink)||!bind_work_slots(w,1))return 2;
 SysFile out,err;out.setStdOut();err.setStdErr();size_t n;
 if(!out.write("boot",4,n)||n!=4||!err.write("diag",4,n))return 3;
 for(uint64_t i=1;i<=1000;++i){
  if(!begin_log_attempt(i)||begin_log_attempt(i+1)||view_log(LogSlot::JobOutput,v))return 4;
  if(!out.write("abc\0d",5,n)||n!=5||!err.write("error",5,n))return 5;
  SysFile f;if(!f.open("work/test",RX_O_WRONLY,0,0)||!f.write("data",4,n)||!reset_work_slots())return 6;
  if(!append_log(LogSlot::RuntimeEvents,"x",1)||!finish_log_attempt(i)||finish_log_attempt(i)||begin_log_attempt(i+1)||append_log(LogSlot::JobOutput,"x",1))return 7;
  if(!view_log(LogSlot::JobOutput,v)||v.length!=5||v.bytes[3]!=0||v.bytes[4]!='d'||v.generation!=77||v.invocation!=i||v.dropped)return 8;
  const auto *old=v.bytes;
  if(!view_log(LogSlot::JobErrors,v)||v.length!=5||v.bytes[0]!='e'||v.invocation!=i||release_log_attempt(i+1)||!release_log_attempt(i)||begin_log_attempt(i)||view_log(LogSlot::JobOutput,v))return 9;
  for(size_t j=0;j<log_slot_capacity;++j)if(old[j])return 10;
 }
 if(!view_log(LogSlot::RuntimeEvents,v)||v.length!=1004||v.invocation||v.bytes[0]!='b'||v.bytes[1003]!='x')return 11;
 if(!view_log(LogSlot::RuntimeErrors,v)||v.length!=4||v.bytes[0]!='d')return 12;
 static char full[log_slot_capacity];full[0]='f';full[sizeof full-1]='z';
 if(!begin_log_attempt(1001)||!append_log(LogSlot::JobOutput,full,sizeof full)||append_log(LogSlot::JobOutput,"drop",4)||append_log(LogSlot::JobOutput,"!",1)||!finish_log_attempt(1001)||!view_log(LogSlot::JobOutput,v)||v.length!=sizeof full||v.dropped!=5||v.bytes[0]!='f'||v.bytes[sizeof full-1]!='z'||!release_log_attempt(1001))return 13;
 SysFile log;if(log.open("logs/umi/events",RX_O_WRONLY|RX_O_CREAT,0,0))return 14;
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return check();}
#else
int main(){int rc=check();if(rc)printf("FAIL %d\n",rc);else puts("PASS 1000 separate runtime/job log lifecycle suites, binary output, overflow accounting and workspace reset independence");return rc;}
#endif
