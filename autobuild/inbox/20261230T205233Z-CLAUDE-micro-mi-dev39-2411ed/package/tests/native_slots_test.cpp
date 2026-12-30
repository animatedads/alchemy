#include <stdint.h>
#include <unistd.h>
#include "SysFile.hpp"
#include "SysFileSystem.hpp"
#include "ResourceFiles.hpp"
#include <errno.h>
#include <stdio.h>
namespace {
int check(){
 unsigned char immutable[]={42,0,19},scratch[64]={},out[16]={};
 const umi::ResourceFile resources[]={{"classes/customer.cls",immutable,3},{"input/chunk",immutable,3}};
 const umi::WorkSlot slots[]={{"work/cache",scratch,sizeof scratch,0,true},{"output/result",out,sizeof out,0,false}};
 const umi::WorkSlot duplicate[]={slots[0],slots[0]};
 const umi::WorkSlot overlap[]={{"a",scratch,32,0,true},{"b",scratch+16,32,0,true}};
 const umi::WorkSlot alias[]={{"a",immutable,3,0,true}};
 const umi::WorkSlot collision[]={{"classes/customer.cls",scratch,64,0,true}};
 if(!umi::bind_resources(resources,2)||umi::bind_work_slots(duplicate,2)||umi::bind_work_slots(overlap,2)||umi::bind_work_slots(alias,1)||umi::bind_work_slots(collision,1)||!umi::bind_work_slots(slots,2)||umi::bind_work_slots(slots,2))return 1;
 using F=SysFileSystem;
 if(!F::canWrite("work/cache")||F::isReadOnly("work/cache")||F::fileExists("output/result")||F::canWrite("classes/customer.cls")||!F::isReadOnly("input/chunk"))return 2;
 for(int i=0;i<10000;++i){
   SysFile a,b,c,d;size_t n=0;int64_t z=0;char buf[64];
   if(!a.open("work/cache",RX_O_RDWR|RX_O_TRUNC,0,0)||!b.open("work/cache",RX_O_RDONLY,0,0)||!a.write("A\0B",3,n)||n!=3||!b.getSize(z)||z!=3||!b.read(buf,3,n)||n!=3||buf[0]!='A'||buf[1]!=0||buf[2]!='B')return 3;
   if(!a.setPosition(8,z)||!a.write("C",1,n)||!b.getSize(z)||z!=9||!b.setPosition(3,z)||!b.read(buf,6,n)||n!=6||buf[5]!='C')return 4;
   for(int j=0;j<5;++j)if(buf[j])return 5;
   if(!c.open("work/cache",RX_O_WRONLY|RX_O_APPEND,0,0)||!c.setPosition(0,z)||!c.putLine("D",1,n)||n!=2||!a.getSize(z)||z!=11||scratch[9]!='D'||scratch[10]!='\n')return 6;
   if(!a.setPosition(63,z)||a.write("xy",2,n)||n||a.errorInfo()!=ENOSPC||!a.getSize(z)||z!=11||a.putLine("z",1,n)||n||a.errorInfo()!=ENOSPC||scratch[63])return 7;
   if(!a.open("work/cache",RX_O_RDWR|RX_O_TRUNC,0,0)||!b.getSize(z)||z||b.hasData())return 8;
   for(auto v:scratch)if(v)return 9;
   if(!d.open("output/result",RX_O_CREAT|RX_O_WRONLY|RX_O_TRUNC,0,0)||!d.write("result",6,n)||n!=6||!F::fileExists("output/result")||F::getFileLength("output/result")!=6)return 10;
   if(c.open("output/result",RX_O_CREAT|RX_O_EXCL|RX_O_WRONLY,0,0)||c.errorInfo()!=EEXIST||c.open("unknown",RX_O_CREAT|RX_O_WRONLY,0,0)||c.errorInfo()!=ENOENT||c.open("input/chunk",RX_O_RDWR,0,0)||c.errorInfo()!=EROFS)return 11;
   if(F::isDirectory("classes")||F::makeDirectory("classes")||F::deleteFile("work/cache")!=EROFS||immutable[0]!=42||immutable[1]!=0||immutable[2]!=19)return 12;
 }
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return check();}
#else
int main(){int rc=check();if(rc)printf("FAIL %d\n",rc);else puts("PASS 10000 bounded virtual file slot suites");return rc;}
#endif
