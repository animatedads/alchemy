#include "automaton.hpp"
#include "heap.h"
#include "RegexPackageNative.hpp"
#include "SysLibrary.hpp"
#include "oorexxapi.h"
#include <string.h>
#include <limits.h>
#include <errno.h>
#include <stdlib.h>
extern "C" long __isoc23_strtol(const char *,char **,int) noexcept;
extern "C" void (*__init_array_start[])(),(*__init_array_end[])();
extern "C" void __cxa_finalize(void*) noexcept;
alignas(16) static unsigned char arena[2*1024*1024];
extern "C" int eh_host_main(){
    umi::Heap h;if(!h.init(arena,sizeof arena)||!umi::bind_cxx_heap(h))return 1;
    for(auto p=__init_array_start;p!=__init_array_end;++p)(*p)();
    if(!umi::bind_libraries(&umi::regex_library(),1))return 2;
    SysLibrary l;if(!l.load("rxregexp"))return 3;
    auto get=reinterpret_cast<RexxPackageEntry*(*)()>(l.getProcedure("RexxGetPackage"));
    if(!get||strcmp(get()->packageName,"rxregexp")||!get()->methods)return 4;
    const char* names[]={"RegExp_Init","RegExp_Uninit","RegExp_Parse","RegExp_Pos","RegExp_Match"};
    for(int i=0;i<5;++i)if(strcmp(get()->methods[i].name,names[i])||!get()->methods[i].entryPoint)return 5;
    if(get()->methods[5].name||!l.unload())return 6;
    const char *n=" -9223372036854775808z";char* e=nullptr;errno=0;
    if(__isoc23_strtol(n,&e,10)!=LONG_MIN||*e!='z'||errno)return 7;
    errno=0;if(__isoc23_strtol("9223372036854775808",&e,10)!=LONG_MAX||errno!=ERANGE)return 8;
    auto before=h.available();
    for(int i=0;i<1000;++i){
        {automaton a; if(a.parse("ab+c")||!a.match("abbbc",5)||a.match("ac",2))return 9;
         if(a.parse("[0-9][0-9]")||!a.match("42",2)||a.match("4a",2))return 10;
         if(a.parse("(a|b)*c")||!a.match("abbaac",6)||a.match("abbad",5))return 11;
         if(a.parse("(a*)*")||!a.match("aaaa",4))return 12;
         a.setMinimal(true);if(a.parse("ab+")||!a.match("abxyz",5)||a.getCurrentPos()!=2)return 13;
         if(a.parse("(")==0)return 14;
        }
        if(!h.valid()||h.available()!=before)return 15;
    }
    __cxa_finalize(nullptr);return 0;
}
