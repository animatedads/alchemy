#include "rexx.h"
#include "heap.h"
#include "activity.h"
#include "Platform.hpp"
#include "SavedImage.hpp"
#include "ResourceFiles.hpp"
#include "StaticLibraries.hpp"
#include "NativeCalendar.hpp"
#include "NativeStdio.hpp"
#include "NativeBoundary.hpp"
#include "RegexPackageNative.hpp"
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <sys/ioctl.h>
#include <errno.h>
extern "C" uint32_t arc4random() noexcept;
extern "C" unsigned char stack_bottom[],stack_top[],full_image_start[],full_image_end[];
extern "C" unsigned char json_start[],json_end[],logical_start[],logical_end[],regex_start[],regex_end[],json_suite_start[],json_suite_end[],constructs_start[],constructs_end[];
extern "C" void (*__init_array_start[])(),(*__init_array_end[])();
namespace {
alignas(16) unsigned char arena[64*1024*1024], workers[3][512*1024];
uint64_t tick=0;
uint64_t now(void*){return tick;}
void idle(void*,uint64_t t){tick=t;}
// Linux witness output only. No host facilities exposed to Rexx itself.
bool sink(void*,int fd,const char* p,size_t n){long rc;asm volatile("syscall":"=a"(rc):"a"(1L),"D"(long(fd)),"S"(p),"d"(n):"rcx","r11","memory");return rc==long(n);}
void msg(const char* s){sink(nullptr,1,s,strlen(s));}
void terminal(int){msg("GENERATION TERMINATION\n");}
bool fixture_entropy(void* p,unsigned char* out,size_t n){for(size_t i=0;i<n;++i)out[i]=static_cast<unsigned char>(i+17);return *static_cast<bool*>(p);}
int boundary_test(){
    unsigned char b[257];memset(b,0xA5,sizeof b);
    if(getentropy(b,8)!=-1||errno!=EIO||b[0]!=0xA5)return 20;
    if(getentropy(b,257)!=-1||b[0]!=0xA5||getentropy(nullptr,0)!=0)return 21;
    if(open("/dev/urandom",O_RDONLY)!=-1||errno!=ENOSYS||read(0,b,1)!=-1||errno!=EBADF||close(1)!=-1||errno!=EBADF||ioctl(0,0)!=-1||errno!=ENOTTY)return 22;
    bool good=false;
    if(!umi::bind_entropy(fixture_entropy,&good)||umi::bind_entropy(fixture_entropy,&good))return 23;
    for(unsigned j=0;j<1000;++j){
        good=false;memset(b,0xA5,sizeof b);
        if(getentropy(b,256)!=-1||b[0]!=0xA5||b[255]!=0xA5)return 24;
        good=true;if(getentropy(b,256)||b[0]!=17||b[255]!=16||b[256]!=0xA5||arc4random()!=0x14131211u)return 25;
    }
    msg("PASS 1000 entropy boundary suites; deterministic fixture only\n");return 0;
}
}
extern "C" int eh_host_main(){
    umi::Heap heap;if(!heap.init(arena,sizeof arena)||!umi::bind_cxx_heap(heap))return 1;
    msg("heap bound\n");
    umi::Activities a;if(!a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{now,idle,nullptr}))return 2;
    umi::Platform platform;if(!platform.bind(a,workers,sizeof workers[0]))return 3;
    if(!umi::bind_calendar(a,{1,0,0})||!umi::bind_native_stdio(sink,nullptr)||!umi::bind_termination(terminal))return 4;
    if(!umi::bind_saved_image(full_image_start,uintptr_t(full_image_end)-uintptr_t(full_image_start)))return 5;
    // The resource catalogue and all backing bytes live for this witness generation.
    const umi::ResourceFile resources[]={
        {"json.cls",json_start,uintptr_t(json_end)-uintptr_t(json_start)},
        {"logicalwrapper.cls",logical_start,uintptr_t(logical_end)-uintptr_t(logical_start)},
        {"rxregexp.cls",regex_start,uintptr_t(regex_end)-uintptr_t(regex_start)},
        {"test_all_constructs.json",constructs_start,uintptr_t(constructs_end)-uintptr_t(constructs_start)}};
    if(!umi::bind_resources(resources,4,sink,nullptr))return 6;
    if(!umi::bind_libraries(&umi::regex_library(),1))return 8;
    static unsigned char work[6][65536];
    const umi::WorkSlot slots[]={
        {"test_xml_xsd_tmp.xml",work[0],sizeof work[0],0,false},
        {"test_xml_dtd_tmp.xml",work[1],sizeof work[1],0,false},
        {"test_xslt_xsd_tmp.xml",work[2],sizeof work[2],0,false},
        {"test_xslt_dtd_tmp.xml",work[3],sizeof work[3],0,false},
        {"tmp/test_json_io.json",work[4],sizeof work[4],0,false},
        {"tmp/test_json_io_legible.json",work[5],sizeof work[5],0,false}};
    if(!umi::bind_work_slots(slots,6))return 9;
    msg("before constructors\n");
    for(auto p=__init_array_start;p!=__init_array_end;++p)(*p)();
    msg("after constructors\n");
#ifdef UMI_JSON_SUITE
    static char src[128*1024];size_t source_len=uintptr_t(json_suite_end)-uintptr_t(json_suite_start);
    if(source_len>=sizeof src)return 10;
    memcpy(src,json_suite_start,source_len);
#elif defined(UMI_PERSONALITY_PROBE)
    char src[]="j = .json~new\nif j~fromJSON('42') <> 42 then exit 12\nif j~fromJSON('[1,2,3]')~items <> 3 then exit 13\nsay 'JSON PASS'\nr = .RegularExpression~new('[a-z]+')\nif r~match('abc') <> 1 then exit 14\nif r~match('123') <> 0 then exit 15\nsay 'REGEX PASS'\nreturn 42\n::requires 'json.cls'\n::requires 'rxregexp.cls'\n";
#else
    char src[]="if .probe~new(21)~twice <> 42 then exit 10\nif .array~of('a','b','c')~items <> 3 then exit 11\nreturn '42'\n::class probe\n::method init\n expose value\n use strict arg value\n::method twice\n expose value\n return value * 2\n";
#endif
#ifndef UMI_JSON_SUITE
    size_t source_len=sizeof src-1;
#endif
    RXSTRING instore[2]{};MAKERXSTRING(instore[0],src,source_len);RXSTRING result{};short program_rc=-1;
    msg("before RexxStart\n");int rc=RexxStart(0,nullptr,"umi-native-witness",instore,nullptr,RXFUNCTION,nullptr,&program_rc,&result);
    msg("after RexxStart\n");
    printf("RexxStart=%d program_rc=%d result=%.*s\n",rc,int(program_rc),result.strptr?int(result.strlength):0,result.strptr?result.strptr:"");
#ifdef UMI_JSON_SUITE
    bool good=rc==0&&program_rc==0;
#else
    bool good=rc==0&&program_rc==42&&result.strptr&&result.strlength==2&&!memcmp(result.strptr,"42",2);
#endif
    if(result.strptr)RexxFreeMemory(result.strptr);
    if(instore[1].strptr)RexxFreeMemory(instore[1].strptr);
#ifdef UMI_JSON_SUITE
    if(good)msg("PASS upstream JSON suite returned zero\n");
#elif defined(UMI_PERSONALITY_PROBE)
    if(good)msg("PASS actual native interpreter JSON and regex result 42\n");
#else
    if(good)msg("PASS actual native interpreter class/method/array result 42\n");
#endif
    return good?boundary_test():7;
}
