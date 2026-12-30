#include "RexxCore.h"
#include "SysInterpreterInstance.hpp"
#include "ResourceFiles.hpp"
#include "heap.h"
#include <stdio.h>
namespace {
int check(){
 unsigned char b[]={1};const umi::ResourceFile r[]={{"classes/customer.cls",b,1},{"classes/domain/customer.cls",b,1},{"custom/customer.cls",b,1}};
 if(!umi::bind_resources(r,3))return 1;
 for(unsigned i=0;i<1000;++i){SysSearchPath p("classes/domain/","custom");FileNameBuffer result;
 if(p.path!="classes/domain/:.:custom:classes"||!SysFileSystem::searchName("customer",p.path,".cls",result)||result!="classes/domain/customer.cls")return 2;
 SysSearchPath q(nullptr,"custom");if(!SysFileSystem::searchName("customer",q.path,".cls",result)||result!="custom/customer.cls")return 3;
 SysSearchPath t(nullptr,nullptr);if(!SysFileSystem::searchName("customer",t.path,".cls",result)||result!="classes/customer.cls")return 4;}
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
alignas(16) static unsigned char arena[2*1024*1024];
extern "C" int eh_host_main(){umi::Heap h;if(!h.init(arena,sizeof arena)||!umi::bind_cxx_heap(h))return 90;int rc=check();return rc?rc:(h.valid()?0:91);}
#else
int main(){int rc=check();if(rc)printf("FAIL %d\n",rc);else puts("PASS 1000 genuine SysSearchPath constructor and class lookup suites");return rc;}
#endif
