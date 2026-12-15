#include "RexxCore.h"
#include "SystemInterpreter.hpp"
#include "SysProcess.hpp"
#include "FileNameBuffer.hpp"
#include "NativeLifecycle.hpp"
#include "NativeInstance.hpp"
#include "heap.h"
#include <errno.h>
#include <stdio.h>
namespace {
#define CHECK(x) do{if(!(x))return __LINE__;}while(0)
int check(){
 using S=SystemInterpreter;
 char key[4]={'K','0','0',0};char maxname[65],maxvalue[1025];
 memset(maxname,'n',sizeof maxname);maxname[63]=0;maxname[64]=0;
 memset(maxvalue,'v',sizeof maxvalue);maxvalue[1023]=0;maxvalue[1024]=0;
 CHECK(strcmp(S::getPlatformName(),"REXXOS-UMI")==0);
 CHECK(SysProcess::getExecutableFullPath()==nullptr&&SysProcess::getLibraryLocation()==nullptr);
 SysProcess::beep(440,1);
 static unsigned char snapshot[umi::environment_snapshot_size],nested[umi::environment_snapshot_size];
 for(unsigned i=0;i<1000;++i){
  for(unsigned target=0;target<5;++target){
   unsigned calls=0;bool ordered=true;auto stage=[&](unsigned n){return [&calls,&ordered,n,target](){if(calls!=n)ordered=false;++calls;return n==target;};};
   bool resolved=umi::resolve_external(stage(0),stage(1),stage(2),stage(3));
   CHECK(ordered&&resolved==(target<4)&&calls==(target<4?target+1:4));
  }
  S::startInterpreter();FileNameBuffer b(8);
  CHECK(!S::getEnvironmentVariable("PATH",b)&&b.isEmpty());
  S::setEnvironmentVariable("Path","classes");CHECK(errno==0&&S::getEnvironmentVariable("Path",b)&&b=="classes");
  CHECK(!S::getEnvironmentVariable("PATH",b)&&b.isEmpty());
  S::setEnvironmentVariable("Path","");CHECK(errno==0&&S::getEnvironmentVariable("Path",b)&&b.isEmpty());
  S::setEnvironmentVariable("Path",nullptr);CHECK(errno==0&&!S::getEnvironmentVariable("Path",b));
  S::setEnvironmentVariable(maxname,maxvalue);CHECK(errno==0&&S::getEnvironmentVariable(maxname,b)&&strlen(b)==1023);
  maxvalue[1023]='v';S::setEnvironmentVariable(maxname,maxvalue);CHECK(errno==E2BIG&&S::getEnvironmentVariable(maxname,b)&&strlen(b)==1023);maxvalue[1023]=0;
  S::setEnvironmentVariable(maxname,nullptr);maxname[63]='n';S::setEnvironmentVariable(maxname,"bad");CHECK(errno==EINVAL);maxname[63]=0;
  S::setEnvironmentVariable("bad=name","x");CHECK(errno==EINVAL);S::setEnvironmentVariable(nullptr,"x");CHECK(errno==EINVAL);
  for(unsigned j=0;j<32;++j){key[1]=char('0'+j/10);key[2]=char('0'+j%10);S::setEnvironmentVariable(key,"item");CHECK(errno==0);}
  S::setEnvironmentVariable("extra","x");CHECK(errno==ENOSPC&&!S::getEnvironmentVariable("extra",b));
  for(unsigned j=0;j<32;++j){key[1]=char('0'+j/10);key[2]=char('0'+j%10);CHECK(S::getEnvironmentVariable(key,b)&&b=="item");}
  S::setEnvironmentVariable("K00","new");CHECK(errno==0&&S::getEnvironmentVariable("K00",b)&&b=="new");
  S::setEnvironmentVariable("K00",nullptr);S::setEnvironmentVariable("extra","x");CHECK(errno==0&&S::getEnvironmentVariable("extra",b)&&b=="x");
  CHECK(!umi::save_environment(snapshot,sizeof snapshot-1));
  CHECK(umi::save_environment(snapshot,sizeof snapshot));
  S::setEnvironmentVariable("extra","nested");CHECK(umi::save_environment(nested,sizeof nested));
  S::setEnvironmentVariable("extra","third");
  CHECK(!umi::restore_environment(nested,sizeof nested-1)&&S::getEnvironmentVariable("extra",b)&&b=="third");
  CHECK(umi::restore_environment(nested,sizeof nested)&&S::getEnvironmentVariable("extra",b)&&b=="nested");
  CHECK(umi::restore_environment(snapshot,sizeof snapshot)&&S::getEnvironmentVariable("extra",b)&&b=="x");
  memset(snapshot,'x',64);CHECK(!umi::restore_environment(snapshot,sizeof snapshot)&&S::getEnvironmentVariable("extra",b)&&b=="x");
  umi::reset_environment();CHECK(!S::getEnvironmentVariable("extra",b)&&!S::getEnvironmentVariable("K31",b));
  S::setEnvironmentVariable("retired","private");S::terminateInterpreter();CHECK(!S::getEnvironmentVariable("retired",b)&&b.isEmpty());
 }
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
#include "activity.h"
extern "C" char stack_bottom[],stack_top[];
extern "C" void (*__init_array_start[])(),(*__init_array_end[])();
static uint64_t tick(void*){return 0;}
static void idle(void*,uint64_t){}
alignas(16) static unsigned char arena[2*1024*1024];
extern "C" int eh_host_main(){umi::Heap h;if(!h.init(arena,sizeof arena)||!umi::bind_cxx_heap(h))return 90;umi::Activities a;if(!a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{tick,idle,nullptr}))return 91;for(auto p=__init_array_start;p!=__init_array_end;++p)(*p)();auto before=h.available();int rc=check();return rc?rc:((h.valid()&&h.available()==before&&a.close())?0:92);}
#else
int main(){int rc=check();if(rc)printf("FAIL line %d\n",rc);else puts("PASS 1000 private environment/platform lifecycle suites");return rc;}
#endif
