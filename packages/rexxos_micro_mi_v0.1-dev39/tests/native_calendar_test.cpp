#include "RexxCore.h"
#include "RexxDateTime.hpp"
#include "SystemInterpreter.hpp"
#include "NativeCalendar.hpp"
#include <time.h>
#ifndef UMI_NATIVE_PROBE
#include <pthread.h>
#include <cstdio>
extern "C" time_t umi_test_time(time_t*) noexcept;
#else
extern "C" char stack_bottom[],stack_top[];
extern "C" void (*__init_array_start[])(),(*__init_array_end[])();
#define umi_test_time time
#endif
#define CHECK(x) do {if(!(x))return __LINE__;}while(0)
namespace {
struct Tick{uint64_t now=0;};
uint64_t read(void*p){return static_cast<Tick*>(p)->now;}
void idle(void*p,uint64_t t){static_cast<Tick*>(p)->now=t;}
constexpr int64_t lo=-62135596800000000LL,hi=253402300799999999LL;
int check(){
    umi::CalendarDate d{};int64_t us=123;time_t sec=123;
    CHECK(!umi::calendar_now(us)&&us==123&&umi_test_time(&sec)==-1&&sec==123);
    CHECK(!umi::calendar_decode(lo-1,d)&&!umi::calendar_decode(hi+1,d));
    CHECK(umi::calendar_decode(lo,d)&&d.year==1&&d.month==1&&d.day==1&&d.hour==0);
    CHECK(umi::calendar_decode(hi,d)&&d.year==9999&&d.month==12&&d.day==31&&d.second==59&&d.microsecond==999999);
    CHECK(umi::calendar_decode(-1,d)&&d.year==1969&&d.month==12&&d.day==31&&d.hour==23&&d.minute==59&&d.second==59&&d.microsecond==999999);
    CHECK(umi::calendar_decode(951782400000000LL,d)&&d.year==2000&&d.month==2&&d.day==29);
    CHECK(umi::calendar_decode(-2203891200000000LL,d)&&d.year==1900&&d.month==3&&d.day==1);
    umi::Activities a;Tick t;
#ifdef UMI_NATIVE_PROBE
    CHECK(a.init(stack_bottom,uintptr_t(stack_top)-uintptr_t(stack_bottom),{read,idle,&t}));
#else
    pthread_attr_t attr;void *base=nullptr;size_t size=0;
    CHECK(!pthread_getattr_np(pthread_self(),&attr));CHECK(!pthread_attr_getstack(&attr,&base,&size));CHECK(!pthread_attr_destroy(&attr));CHECK(a.init(base,size,{read,idle,&t}));
#endif
    CHECK(!umi::bind_calendar(a,{0,0,0})&&!umi::bind_calendar(a,{1,0,1})&&!umi::bind_calendar(a,{1,hi+1,0}));
    uint64_t rng=0x982137654abcdef0ULL;
    for(uint64_t i=1;i<=100000;++i){
        rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;
        int64_t value=lo+static_cast<int64_t>(rng%static_cast<uint64_t>(hi-lo+1));
        CHECK(umi::bind_calendar(a,{i,value,t.now}));
        CHECK(!umi::bind_calendar(a,{i+1,value,t.now}));
        CHECK(umi::calendar_now(us)&&us==value);
        RexxDateTime stamp;SystemInterpreter::getCurrentTime(&stamp);
        CHECK(stamp.valid&&stamp.timeZoneOffset==0&&stamp.getUnixTime()==value/1000000-(value%1000000<0));
        CHECK(umi_test_time(&sec)==stamp.getUnixTime()&&sec==stamp.getUnixTime());
#ifndef UMI_NATIVE_PROBE
        tm host{};CHECK(gmtime_r(&sec,&host));
        CHECK(stamp.year==host.tm_year+1900&&stamp.month==host.tm_mon+1&&stamp.day==host.tm_mday&&stamp.hours==host.tm_hour&&stamp.minutes==host.tm_min&&stamp.seconds==host.tm_sec);
#endif
        CHECK(stamp.microseconds==(value%1000000+1000000)%1000000);
        ++t.now; if(value<hi){CHECK(umi::calendar_now(us)&&us==value+1);}
        CHECK(!umi::unbind_calendar(a,i+1)&&umi::unbind_calendar(a,i));
    }
    CHECK(umi::bind_calendar(a,{100001,hi,t.now}));++t.now;CHECK(!umi::calendar_now(us)&&umi_test_time(nullptr)==-1);CHECK(umi::unbind_calendar(a,100001));
    CHECK(umi::bind_calendar(a,{100002,0,t.now}));--t.now;CHECK(!umi::calendar_now(us));CHECK(umi::unbind_calendar(a,100002));
    CHECK(a.close());return 0;
}
}
#ifdef UMI_NATIVE_PROBE
extern "C" int eh_host_main(){for(auto p=__init_array_start;p!=__init_array_end;++p)(*p)();return check();}
#else
int main(){int rc=check();if(rc)std::printf("FAIL line %d\n",rc);else std::puts("PASS 100000 Gregorian UTC anchor suites with genuine RexxDateTime and host gmtime_r comparison");return rc?1:0;}
#endif
