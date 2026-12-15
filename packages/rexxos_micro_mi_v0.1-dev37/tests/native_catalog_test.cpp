#include <stdint.h>
#include <unistd.h> // upstream AutoClose declaration only
#include "SysFileSystem.hpp"
#include "SysLibrary.hpp"
#include "oorexxapi.h"
#include "StaticLibraries.hpp"
#include "ResourceFiles.hpp"
#include <errno.h>
namespace {
RexxPackageEntry first={STANDARD_PACKAGE_HEADER 0,"fixture-first","1",nullptr,nullptr,nullptr,nullptr};
RexxPackageEntry second={STANDARD_PACKAGE_HEADER 0,"fixture-second","1",nullptr,nullptr,nullptr,nullptr};
RexxPackageEntry *getFirst(){return &first;}
RexxPackageEntry *getSecond(){return &second;}
int callFirst(int n){return n+1;}
int callSecond(int n){return n*2;}
int check(){
 const unsigned char bytes[]={1,0,2};const umi::ResourceFile files[]={{"a.rex",bytes,3},{"empty",nullptr,0},{"dir/.name",bytes,3}};
 if(!umi::bind_resources(files,3))return 1;
 const umi::StaticSymbol f[]={{"RexxGetPackage",reinterpret_cast<void*>(getFirst)},{"call",reinterpret_cast<void*>(callFirst)}};
 const umi::StaticSymbol s[]={{"RexxGetPackage",reinterpret_cast<void*>(getSecond)},{"call",reinterpret_cast<void*>(callSecond)}};
 const umi::StaticLibrary good[]={{"first",f,2},{"second",s,2}};
 const umi::StaticLibrary duplicate[]={{"first",f,2},{"first",s,2}};
 const umi::StaticLibrary ambiguous[]={{"first",f,2},{"second",f,2}};
 const umi::StaticLibrary badname[]={{"/host/lib",f,2}};
 const umi::StaticSymbol duplicateSym[]={{"call",reinterpret_cast<void*>(callFirst)},{"call",reinterpret_cast<void*>(callSecond)}};
 const umi::StaticLibrary badSym[]={{"first",duplicateSym,2}};
 if(umi::bind_libraries(duplicate,2)||umi::bind_libraries(ambiguous,2)||umi::bind_libraries(badname,1)||umi::bind_libraries(badSym,1)||umi::bind_libraries(nullptr,1)||!umi::bind_libraries(good,2)||umi::bind_libraries(good,2))return 2;
 for(int i=0;i<10000;++i){SysLibrary a,b;
  if(a.getProcedure("call")||a.unload()||!a.load("first")||!b.load("second"))return 3;
  auto af=reinterpret_cast<int(*)(int)>(a.getProcedure("call"));auto bf=reinterpret_cast<int(*)(int)>(b.getProcedure("call"));if(!af||!bf||af(i)!=i+1||bf(i)!=i*2)return 4;
  auto al=reinterpret_cast<RexxPackageEntry*(*)()>(SysLibrary::getPackageLoader(reinterpret_cast<void*>(af)));auto bl=reinterpret_cast<RexxPackageEntry*(*)()>(SysLibrary::getPackageLoader(reinterpret_cast<void*>(bf)));
  if(!al||!bl||al()!=&first||bl()!=&second||a.getProcedure("unknown")||SysLibrary::getPackageLoader(nullptr)||SysLibrary::getPackageLoader(reinterpret_cast<void*>(check)))return 5;
  if(!a.unload()||a.getProcedure("call")||a.unload()||b.load("/host/lib")||b.getProcedure("call")||b.load("FIRST"))return 6;
  using F=SysFileSystem;size_t n=99;
  if(!F::fileExists("a.rex")||!F::isFile("a.rex")||!F::canRead("a.rex")||!F::isReadOnly("a.rex")||F::canWrite("a.rex")||F::isWriteOnly("a.rex")||F::getFileLength("a.rex")!=3||!F::exists("empty")||F::getFileLength("empty")||F::exists("missing")||F::exists("A.rex")||F::exists("/etc/passwd")||umi::resource_length("missing",n)||n!=99)return 7;
  if(F::isDirectory("dir")||F::isLink("a.rex")||!F::isHidden("dir/.name")||F::isHidden("missing")||!F::isCaseSensitive()||!F::isCaseSensitive("a.rex"))return 8;
  if(F::deleteFile("a.rex")!=EROFS||F::deleteDirectory("dir")!=EROFS||F::copyFile("a.rex","b")!=EROFS||F::moveFile("a.rex","b")!=EROFS||F::makeDirectory("x")||F::setFileWritable("a.rex")||F::setFileReadOnly("a.rex")||F::setLastAccessDate("a.rex",0)||F::setLastModifiedDate("a.rex",0)||F::getLastAccessDate("a.rex")!=-999999999999999999LL||F::getLastModifiedDate("a.rex")!=-999999999999999999LL)return 9;
  const char path[]="/dir/file.rex";
  if(F::getPathStart(path)!=path||F::getPathEnd(path)!=path+4||!F::hasExtension(path)||F::hasExtension("dir.ext/file")||F::hasExtension(".hidden")||!F::hasExtension("dir/.hidden")||F::hasExtension("")||!F::hasDirectory(path)||F::hasDirectory("dir/file")||*F::getSeparator()!='/'||*F::getPathSeparator()!=':'||*F::getLineEnd()!='\n')return 10;
 }
 return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return check();}
#else
int main(){int r=check();if(r)printf("FAIL %d\n",r);else puts("PASS 10000 native static library and resource metadata suites");return r;}
#endif
