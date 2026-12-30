#include <unistd.h>
#include "FileNameBuffer.hpp"
#include "ResourceFiles.hpp"
#include "SysFile.hpp"
#include "heap.h"
#include <stdio.h>
namespace {
unsigned char data[]={1,2,3},work[32],out[32];
const umi::ResourceFile resources[]={{"classes/a.cls",data,3},{"classes/nested/a.cls",data,3},{"classes/nested/B.CLS",data,3},{"classes/b.cls",data,3},{"root",data,3},{"classes/collision/child",data,3},{"classes/collision",data,3}};
const umi::WorkSlot slots[]={{"work/cache",work,32,0,true},{"output/result",out,32,0,false}};
int check(){
 if(!umi::bind_resources(resources,7)||!umi::bind_work_slots(slots,2))return 1;
 FileNameBuffer b(16);SysFileIterator::FileAttributes a;
 for(unsigned i=0;i<1000;++i){
  SysFileIterator it("/classes//./",nullptr,b);unsigned flags=0,count=0;
  while(it.hasNext()){it.next(b,a);++count;
   if(b=="a.cls"&&!a.isDirectory()&&a.findFileData.st_size==3)flags|=1;
   else if(b=="nested"&&a.isDirectory())flags|=2;
   else if(b=="b.cls"&&!a.isDirectory())flags|=4;
   else if(b=="collision"&&!a.isDirectory())flags|=8;
   else return 2;
  }
  if(count!=4||flags!=15)return 3;
  it.next(b,a);if(!b.isEmpty()||a.findFileData.st_mode)return 4;
  SysFileIterator gl("classes/nested","?.cls",b,true);count=0;while(gl.hasNext()){gl.next(b,a);if(b!="a.cls"&&b!="B.CLS")return 5;++count;}if(count!=2)return 6;
  SysFileIterator cs("classes/nested","*.cls",b);cs.next(b,a);if(b!="a.cls"||cs.hasNext())return 7;
  SysFileIterator bad("../classes","*",b);if(bad.hasNext())return 8;
  SysFileIterator missing("/etc","*",b);if(missing.hasNext())return 9;
  SysFileIterator absent("output",nullptr,b);if(absent.hasNext())return 10;
  SysFile file;if(!file.open("output/result",RX_O_WRONLY|RX_O_CREAT,0,0))return 11;
  size_t n;if(!file.write("xy",2,n))return 12;
  SysFileIterator present("output","r*",b);if(!present.hasNext())return 13;
  present.next(b,a);if(b!="result"||a.findFileData.st_size!=2||(a.findFileData.st_mode&0200)==0)return 14;
  SysFileIterator stale("output",nullptr,b);if(!stale.hasNext()||!umi::reset_work_slots()||stale.hasNext())return 15;
  stale.next(b,a);if(!b.isEmpty())return 16;
  SysFileIterator root("/",nullptr,b);count=0;flags=0;while(root.hasNext()){root.next(b,a);++count;if(b=="classes"&&a.isDirectory())flags|=1;else if(b=="work"&&a.isDirectory())flags|=2;else if(b=="root"&&!a.isDirectory())flags|=4;else return 17;}if(count!=3||flags!=7)return 18;
  SysFileIterator closed("classes",nullptr,b);closed.close();closed.close();if(closed.hasNext())return 19;
 }
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
alignas(16) static unsigned char arena[2*1024*1024];
extern "C" int eh_host_main(){umi::Heap h;if(!h.init(arena,sizeof arena)||!umi::bind_cxx_heap(h))return 90;auto before=h.available();int rc=check();return rc?rc:((h.valid()&&h.available()==before)?0:91);}
#else
int main(){int rc=check();if(rc)printf("FAIL %d\n",rc);else puts("PASS 1000 virtual iterator suites");return rc;}
#endif
