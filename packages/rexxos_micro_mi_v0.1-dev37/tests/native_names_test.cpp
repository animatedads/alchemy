#include <unistd.h>
#include "FileNameBuffer.hpp"
#include "SysFile.hpp"
#include "ResourceFiles.hpp"
#include "heap.h"
#include <stdio.h>
#include <errno.h>
namespace {
unsigned char image[]={0,1,2,3},work[64],output[64];
unsigned consoleCalls=0;
bool sink(void *,int,const char *,size_t){++consoleCalls;return true;}
int check(){
 const umi::ResourceFile r[]={{"classes/customer.cls",image,4},{"classes/domain/customer.cls",image,4},{"classes/domain/UPPER.cls",image,4},{"customer.cls",image,4},{"input/chunk",image,4}};
 const umi::WorkSlot w[]={{"work/cache",work,sizeof work,0,true},{"output/result",output,sizeof output,0,false}};
 if(!umi::bind_resources(r,5,sink)||!umi::bind_work_slots(w,2))return 1;
 using F=SysFileSystem;
 SysFile immutable;if(!immutable.open("input/chunk",RX_O_RDONLY,0,0))return 2;
 FileNameBuffer name(8);
 for(unsigned i=0;i<10000;++i){
  if(!F::searchName("customer","classes/domain:.:classes",".cls",name)||name!="classes/domain/customer.cls")return 3;
  if(!F::searchName("CUSTOMER","classes:.",".cls",name)||name!="classes/customer.cls")return 4;
  if(!F::searchName("UPPER","classes/domain",".cls",name)||name!="classes/domain/UPPER.cls")return 5;
  if(!F::searchName("/customer.cls","classes/domain",nullptr,name)||name!="customer.cls")return 6;
  if(!F::searchPath("customer.cls","missing::classes",name)||name!="customer.cls")return 7;
  if(F::searchName("../customer.cls","classes",nullptr,name)||!name.isEmpty()||F::searchPath("/etc/passwd",nullptr,name)||!name.isEmpty())return 8;
  F::qualifyStreamName("/output//./result",name);if(name!="output/result")return 9;
  SysFile a,b;if(!a.open("work/cache",RX_O_RDWR,0,0)||!b.open(name,RX_O_WRONLY|RX_O_CREAT,0,0))return 10;
  size_t n;char data[8];int64_t p;
  if(!a.write("old",3,n)||!b.write("secret",6,n)||!a.setPosition(0,p)||!a.ungetc('x'))return 11;
  if(!umi::reset_work_slots()||!F::exists("work/cache")||F::getFileLength("work/cache")||F::exists("output/result"))return 12;
  for(auto c:work)if(c)return 13;
  for(auto c:output)if(c)return 14;
  if(a.read(data,1,n)||n||a.errorInfo()!=EBADF||a.hasData()||a.getSize(p)||a.flush()||b.write("bad",3,n)||n||b.errorInfo()!=EBADF||consoleCalls)return 15;
  SysFile fresh;if(!fresh.open("work/cache",RX_O_RDWR,0,0)||fresh.getHandle()==a.getHandle()||!fresh.write("new",3,n)||!fresh.setPosition(0,p)||!fresh.read(data,3,n)||n!=3||data[0]!='n'||data[1]!='e'||data[2]!='w')return 16;
  if(!immutable.setPosition(0,p)||!immutable.read(data,4,n)||n!=4||data[3]!=3)return 17;
  if(!F::getCurrentDirectory(name)||name!="/"||F::setCurrentDirectory("work")||!F::setCurrentDirectory("/")||F::getTemporaryPath(name)||!name.isEmpty())return 18;
 }
 char tooLong[1025];for(size_t i=0;i<1024;++i)tooLong[i]='a';tooLong[1024]=0;
 F::qualifyStreamName(tooLong,name);if(!name.isEmpty())return 19;
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
alignas(16) static unsigned char arena[2*1024*1024];
extern "C" int eh_host_main(){umi::Heap h;if(!h.init(arena,sizeof arena)||!umi::bind_cxx_heap(h))return 90;auto before=h.available();int rc=check();return rc?rc:((h.valid()&&h.available()==before)?0:91);}
#else
int main(){int rc=check();if(rc)printf("FAIL %d\n",rc);else puts("PASS 10000 logical name and invocation slot reset suites");return rc;}
#endif
