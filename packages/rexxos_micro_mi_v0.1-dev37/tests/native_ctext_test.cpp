#include <locale.h>
#ifndef UMI_NATIVE_PROBE
#include <math.h>
#else
extern "C" double floor(double) noexcept;
extern "C" int abs(int) noexcept;
#endif
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <limits.h>
#include <errno.h>
#include "oorexxapi.h"
#include "NativeCText.hpp"
#ifndef UMI_NATIVE_PROBE
#include <cstdio>
extern "C" double umi_floor(double) noexcept;
extern "C" int umi_abs(int) noexcept;
extern "C" char *umi_strtok(char *,const char*) noexcept;
extern "C" char *umi_strerror(int) noexcept;
extern "C" lconv *umi_localeconv() noexcept;
#else
#define umi_floor floor
#define umi_abs abs
#define umi_strtok strtok
#define umi_strerror strerror
#define umi_localeconv localeconv
#endif
REXX_TYPED_ROUTINE_PROTOTYPE(SysVersion)
REXX_TYPED_ROUTINE_PROTOTYPE(SysGetErrorText)
#define CHECK(c) do {if(!(c))return __LINE__;}while(0)
namespace {
uint64_t bits(double d){uint64_t b;__builtin_memcpy(&b,&d,8);return b;}
double from(uint64_t b){double d;__builtin_memcpy(&d,&b,8);return d;}
// Fixture only for creation of Rexx string objects; no interpreter execution.
RexxStringObject RexxEntry string(RexxThreadContext *,const char *p){return reinterpret_cast<RexxStringObject>(const_cast<char*>(p));}
RexxThreadInterface api{}; RexxThreadContext thread{};
const char *call(uint16_t *(*fn)(RexxCallContext *,ValueDescriptor *),int32_t arg=0){
    ValueDescriptor d[2]{};d[1].value.value_int32_t=arg;RexxCallContext c{&thread,nullptr,d};fn(&c,d);return reinterpret_cast<const char*>(d[0].value.value_RexxStringObject);
}
bool eq(const char *a,const char *b){if(!a||!b)return a==b;while(*a&&*a==*b){++a;++b;}return *a==*b;}
unsigned run(){
    api.NewStringFromAsciiz=string;api.RexxNullString=string(nullptr,"");thread.functions=&api;
    CHECK(SysVersion(nullptr,nullptr)&&SysGetErrorText(nullptr,nullptr));
    auto l=umi_localeconv();CHECK(eq(l->decimal_point,".")&&eq(l->thousands_sep,"")&&eq(l->grouping,"")&&l->frac_digits==CHAR_MAX&&l->int_n_sign_posn==CHAR_MAX);
    CHECK(eq(call(SysVersion),"RexxOS-uMI 0.1-dev28"));
    CHECK(eq(call(SysGetErrorText,EROFS),"Read-only file system"));
    CHECK(eq(call(SysGetErrorText,ENOSPC),"No space left on device"));
    CHECK(eq(umi_strerror(ENOTSUP),"Operation not supported"));
    CHECK(eq(umi_strerror(-1000),"Unknown error")&&!umi_error_text(-1000));
    CHECK(eq(call(SysGetErrorText,-1000),""));
    CHECK(bits(umi_floor(from(0x8000000000000000ULL)))==0x8000000000000000ULL);
    CHECK(bits(umi_floor(from(0x7ff0000000000000ULL)))==0x7ff0000000000000ULL);
    CHECK(bits(umi_floor(from(0xfff0000000000000ULL)))==0xfff0000000000000ULL);
    CHECK(bits(umi_floor(from(0x7ff812345678abcdULL)))==0x7ff812345678abcdULL);
    CHECK(umi_floor(from(1))==0.0&&umi_floor(from(0x8000000000000001ULL))==-1.0);
    CHECK(umi_floor(-4503599627370495.5)==-4503599627370496.0);
    char pending[]="first second";CHECK(eq(umi_strtok(pending," "),"first"));umi_reset_ctext();CHECK(!umi_strtok(nullptr," "));
    for(int i=0;i<10000;++i){
        char text[]="  Dec  15,2026 ";CHECK(eq(umi_strtok(text," "),"Dec"));CHECK(eq(umi_strtok(nullptr," ,"),"15"));CHECK(eq(umi_strtok(nullptr," ,"),"2026"));CHECK(!umi_strtok(nullptr," ,"));CHECK(!umi_strtok(nullptr," ,"));
        char all[]=",,,";CHECK(!umi_strtok(all,","));char none[]="xyz";CHECK(eq(umi_strtok(none,""),"xyz"));CHECK(!umi_strtok(nullptr,""));
        CHECK(umi_abs(i)==i&&umi_abs(-i)==i);
        CHECK(umi_floor(i+0.75)==i&&umi_floor(-i-0.25)==-i-1&&umi_floor(-double(i))==-double(i));
    }
#ifndef UMI_NATIVE_PROBE
    // Bitwise differential comparison against host libm across all finite exponent classes.
    uint64_t rng=123456789;
    for(unsigned i=0;i<200000;++i){rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;double v=from(rng);if(((rng>>52)&2047)==2047)continue;CHECK(bits(umi_floor(v))==bits(::floor(v)));}
#endif
    return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){return run();}
#else
int main(){auto rc=run();if(rc){std::printf("FAIL line %u\n",rc);return 1;}std::puts("PASS 10000 C-text/floor suites and 200000 binary64 differential samples; typed diagnostics");return 0;}
#endif
