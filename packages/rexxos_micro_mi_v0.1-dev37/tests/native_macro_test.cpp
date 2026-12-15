#include "rexx.h"
#include "oorexxapi.h"
#include "RexxInternalApis.h"
#include "MemoryPort.hpp"
#include "ResourceFiles.hpp"
#include "StaticLibraries.hpp"
#include "LocalRegistrationNative.hpp"
#ifndef UMI_NATIVE_PROBE
#include <cstdio>
#endif
alignas(16) static unsigned char arena[2*1024*1024];
static unsigned translations=0;static bool reentry=false;
static int functionA(){return 42;} static int functionB(){return 17;}
static const unsigned char source[]={'a',0,'b'},bad[]={'!'};
static const umi::ResourceFile files[]={{"source",source,sizeof source},{"bad",bad,sizeof bad}};
// Fixture translator only. Production links the genuine InterpreterAPI.cpp.
RexxReturnCode REXXENTRY RexxTranslateInstoreProgram(const char *,CONSTRXSTRING *in,RXSTRING *out){++translations;if(RexxClearMacroSpace()==RXMACRO_NOT_INIT)reentry=true;if(in->strlength!=3)return 1;auto p=static_cast<char*>(umi::allocate_result(4));if(!p)return 1;p[0]='I';for(size_t i=0;i<3;++i)p[i+1]=in->strptr[i];*out={4,p};return 0;}
#define CHECK(c) do{if(!(c))return __LINE__;}while(0)
static unsigned run(){umi::Heap h;
 CHECK(h.init(arena,sizeof arena));
 CHECK(umi::bind_memory(h));
 CHECK(umi::bind_resources(files,2));
 const umi::StaticSymbol symbols[]={{"Entry",reinterpret_cast<void*>(functionA)}};const umi::StaticLibrary libs[]={{"fixture",symbols,1}};
 CHECK(umi::bind_libraries(libs,1));
 const umi::NamedCallback callbacks[]={{umi::CallbackKind::Exit,"callback",reinterpret_cast<void*>(functionA)},{umi::CallbackKind::Subcom,"callback",reinterpret_cast<void*>(functionB)}};
 CHECK(umi::bind_callbacks(callbacks,2));
 CHECK(!umi::bind_callbacks(callbacks,2));
 auto initial=h.available();for(unsigned j=0;j<1000;++j){unsigned short pos=99;RXSTRING out{};REXXPFN p=nullptr;
 CHECK(RexxResolveRoutine("missing",&p)==RXFUNC_NOTREG&&!p);
 CHECK(!RexxResolveExit("CALLBACK",&p)&&p==reinterpret_cast<void*>(functionA));
 CHECK(!RexxResolveSubcom("callback",&p)&&p==reinterpret_cast<void*>(functionB));
 CHECK(RexxResolveExit("absent",&p)==RXEXIT_NOTREG&&!p);
 CHECK(RexxRegisterFunctionDll("fn","missing","Entry")==RXFUNC_MODNOTFND);
 CHECK(RexxRegisterFunctionDll("fn","fixture","bad")==RXFUNC_ENTNOTFND);
 CHECK(!RexxRegisterFunctionDll("fn","fixture","Entry"));
 CHECK(RexxRegisterFunctionDll("FN","fixture","Entry")==RXFUNC_DEFINED);
 CHECK(!RexxQueryFunction("FN"));
 CHECK(!RexxResolveRoutine("fN",&p)&&reinterpret_cast<int(*)()>(p)()==42);
 CHECK(!RexxDeregisterFunction("FN"));
 CHECK(RexxQueryFunction("fn")==RXFUNC_NOTREG);
 CHECK(RexxAddMacro("x","source",0)==RXMACRO_INVALID_POSITION);
 CHECK(RexxAddMacro("x","missing",1)==RXMACRO_SOURCE_NOT_FOUND);
 CHECK(!RexxAddMacro("x","source",1));
 CHECK(!RexxQueryMacro("X",&pos)&&pos==1);
 CHECK(!RexxResolveMacroFunction("X",&out)&&out.strlength==4&&out.strptr[2]==0);out.strptr[0]='X';
 CHECK(umi::release_memory(out.strptr));char buf[8];out={sizeof buf,buf};
 CHECK(!RexxResolveMacroFunction("x",&out)&&out.strptr==buf&&buf[0]=='I');
 CHECK(RexxAddMacro("X","bad",2)==RXMACRO_SOURCE_NOT_FOUND);
 CHECK(!RexxQueryMacro("x",&pos)&&pos==1);
 CHECK(!RexxReorderMacro("x",2));
 CHECK(!RexxQueryMacro("x",&pos)&&pos==2);
 CHECK(!RexxAddMacro("X","source",1));
 CHECK(RexxSaveMacroSpace(0,nullptr,"target")==RXMACRO_FILE_ERROR);
 CHECK(RexxLoadMacroSpace(0,nullptr,"target")==RXMACRO_FILE_ERROR);
 void *blocks[128];size_t count=0;while(h.available()){size_t n=h.available();void *p=nullptr;while(n&&!p){p=h.allocate(n);if(!p)n-=16;}CHECK(p&&count<128);blocks[count++]=p;}out={};
 CHECK(RexxResolveMacroFunction("x",&out)==RXMACRO_NO_STORAGE&&!out.strptr);
 CHECK(RexxAddMacro("x","source",1)==RXMACRO_NO_STORAGE);while(count)CHECK(h.release(blocks[--count]));
 CHECK(!RexxDropMacro("X"));
 CHECK(RexxDropMacro("x")==RXMACRO_NOT_FOUND);
 CHECK(!RexxClearMacroSpace());
 CHECK(h.valid()&&h.available()==initial);}
 CHECK(reentry&&translations==3000);return 0;}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run();}
#else
int main(){auto rc=run();if(rc){std::printf("FAIL line %u\n",rc);return 1;}std::puts("PASS 1000 macrospace and static registration suites (fixture translator)");return 0;}
#endif
