#include "RexxCore.h"
#include "RexxUtilCommon.hpp"
#include "ResourceFiles.hpp"
#include "heap.h"
#include "SysFile.hpp"
#include <stdio.h>
namespace {
constexpr unsigned maxRows=16;
char rows[maxRows][256];size_t count,stemCount;bool arrayMode;char stemToken,arrayToken,stringToken;char pending[256];
RexxThreadInterface threadFns{};CallContextInterface callFns{};
RexxThreadContext_ thread{nullptr,&threadFns};RexxCallContext_ call{&thread,&callFns,nullptr};
void store(size_t i,const char *s,size_t n){if(i>=maxRows||n>=sizeof rows[0])__builtin_trap();memcpy(rows[i],s,n);rows[i][n]=0;}
logical_t RexxEntry isArray(RexxThreadContext *,RexxObjectPtr){return arrayMode;}
RexxObjectPtr RexxEntry emptyArray(RexxThreadContext *,RexxObjectPtr,CSTRING){count=0;return NULLOBJECT;}
size_t RexxEntry append(RexxThreadContext *,RexxArrayObject,CSTRING s,size_t n){store(count++,s,n);return count;}
RexxStemObject RexxEntry resolve(RexxCallContext *,RexxObjectPtr){return reinterpret_cast<RexxStemObject>(&stemToken);}
RexxStringObject RexxEntry newString(RexxThreadContext *,CSTRING s,size_t n){if(n>=sizeof pending)__builtin_trap();memcpy(pending,s,n);pending[n]=0;return reinterpret_cast<RexxStringObject>(&stringToken);}
RexxObjectPtr RexxEntry sizeObj(RexxThreadContext *,stringsize_t n){return reinterpret_cast<RexxObjectPtr>(n+1);}
void RexxEntry setStem(RexxThreadContext *,RexxStemObject,size_t i,RexxObjectPtr v){if(!i){stemCount=reinterpret_cast<uintptr_t>(v)-1;return;}if(i!=count+1||v!=reinterpret_cast<RexxObjectPtr>(&stringToken))__builtin_trap();store(count++,pending,strlen(pending));}
void RexxEntry release(RexxThreadContext *,RexxObjectPtr){}
void RexxEntry error(RexxCallContext *,size_t){__builtin_trap();}
void init(){threadFns.IsArray=isArray;threadFns.SendMessage0=emptyArray;threadFns.ArrayAppendString=append;threadFns.NewString=newString;threadFns.StringSizeToObject=sizeObj;threadFns.SetStemArrayElement=setStem;threadFns.ReleaseLocalReference=release;callFns.ResolveStemVariable=resolve;callFns.ThrowException0=error;}
void find(const char *spec,const char *opts,const char *mask=nullptr,const char *change=nullptr,bool asArray=true){arrayMode=asArray;count=0;stemCount=999;TreeFinder f(&call,spec,reinterpret_cast<RexxObjectPtr>(&arrayToken),opts,mask,change);f.findFiles();}
bool has(const char *s){for(size_t i=0;i<count;++i)if(strcmp(s,rows[i])==0)return true;return false;}
bool invalid(const char *s){try{find(s,"O");}catch(TreeFinder::TreeFinderException e){return e==TreeFinder::InvalidFileName;}return false;}
unsigned char data[]={1,2,3},work[16],output[16];
const umi::ResourceFile res[]={{"classes/a.cls",data,3},{"classes/nested/B.CLS",data,3},{"classes/nested/.hidden",data,3},{"root",data,3}};
const umi::WorkSlot slots[]={{"work/cache",work,16,0,true},{"output/result",output,16,0,false}};
#define CHECK(x) do{if(!(x))return __LINE__;}while(0)
int check(){init();CHECK(umi::bind_resources(res,4));CHECK(umi::bind_work_slots(slots,2));
 for(unsigned i=0;i<1000;++i){
  find("classes/*.cls","OFSI");CHECK(count==2&&has("/classes/a.cls")&&has("/classes/nested/B.CLS"));
  find("/classes//./","OD");CHECK(count==1&&has("/classes/nested"));
  find("*","OB");CHECK(count==3&&has("/root")&&has("/classes")&&has("/work"));
  find("classes/nested/*","OF","**+");CHECK(count==1&&has("/classes/nested/.hidden"));
  find("classes/*","OFS","***+");CHECK(count==3);
  find("work/*","OFS","***+");CHECK(count==0);
  find("work/*","OFS","***-");CHECK(count==1&&has("/work/cache"));
  find("classes/a.cls","FLH");CHECK(count==1&&strcmp(rows[0],"0000-00-00 00:00:00                     3  -r--r--r--  /classes/a.cls")==0);
  find("classes/a.cls","FT");CHECK(count==1&&strcmp(rows[0],"00/00/00/00/00           3  -r--r--r--  /classes/a.cls")==0);
  find("work/*","F");CHECK(count==1&&strcmp(rows[0]," 0/00/00   0:00?           0  -rw-------  /work/cache")==0);
  find("classes/*","OF",nullptr,"***-",false);CHECK(count==1&&stemCount==1&&has("/classes/a.cls"));
  CHECK(!umi::resource_writable("classes/a.cls"));
  find("/absent/*","OS");CHECK(count==0);
  CHECK(invalid("../classes/*")&&invalid("classes/../*")&&invalid("C:/*")&&invalid("~/a")&&invalid("a\\b"));
  find("output/*","O");CHECK(count==0);
  {SysFile file;CHECK(file.open("output/result",RX_O_WRONLY|RX_O_CREAT,0,0));size_t n;CHECK(file.write("x",1,n)&&n==1);}
  find("output/*","OF");CHECK(count==1&&has("/output/result"));CHECK(umi::reset_work_slots());
 }
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
#include "activity.h"
extern "C" char stack_bottom[],stack_top[];
extern "C" void (*__init_array_start[])(),(*__init_array_end[])();
alignas(16) unsigned char arena[2*1024*1024];
uint64_t tick(void*){return 0;}void idle(void*,uint64_t){}
extern "C" int eh_host_main(){umi::Heap h;if(!h.init(arena,sizeof arena)||!umi::bind_cxx_heap(h))return 90;umi::Activities a;if(!a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{tick,idle,nullptr}))return 91;for(auto p=__init_array_start;p!=__init_array_end;++p)(*p)();auto before=h.available();int rc=check();return rc?rc:((h.valid()&&h.available()==before&&a.close())?0:92);}
#else
int main(){int rc=check();if(rc)printf("FAIL line %d\n",rc);else puts("PASS 1000 genuine upstream TreeFinder virtual slot suites");return rc;}
#endif
