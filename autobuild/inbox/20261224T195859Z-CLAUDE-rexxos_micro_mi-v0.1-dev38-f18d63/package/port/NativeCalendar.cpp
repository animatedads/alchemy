#include "NativeCalendar.hpp"
#include <time.h>
namespace umi {
namespace {
constexpr int64_t min_us=-62135596800000000LL;
constexpr int64_t max_us=253402300799999999LL;
constexpr int64_t day_us=86400000000LL;
Activities *owner=nullptr;
CalendarAnchor anchor{};
bool leap(int y){return y%4==0&&(y%100!=0||y%400==0);}
bool project(const CalendarAnchor &a,uint64_t now,int64_t &out){
    if(a.utc_us<min_us||a.utc_us>max_us||now<a.monotonic_us)return false;
    uint64_t elapsed=now-a.monotonic_us;
    if(elapsed>static_cast<uint64_t>(max_us-a.utc_us))return false;
    out=a.utc_us+static_cast<int64_t>(elapsed);return true;
}
}
bool bind_calendar(Activities &a,const CalendarAnchor &v){
    uint64_t now;int64_t checked;
    if(owner||!v.generation||!a.sample_clock(now)||!project(v,now,checked))return false;
    anchor=v;owner=&a;return true;
}
bool unbind_calendar(Activities &a,uint64_t generation){
    if(owner!=&a||anchor.generation!=generation||Activities::active()!=&a)return false;
    owner=nullptr;anchor={};return true;
}
bool calendar_now(int64_t &out){
    uint64_t now;return owner&&owner->sample_clock(now)&&project(anchor,now,out);
}
bool calendar_decode(int64_t us,CalendarDate &out){
    if(us<min_us||us>max_us)return false;
    // Shift to year 1, then use exact Gregorian 400-year cycles.
    int64_t total=us-min_us;
    int64_t days=total/day_us,rem=total%day_us;
    int year=1+static_cast<int>(days/146097)*400;days%=146097;
    while(days>=365+int(leap(year))){days-=365+int(leap(year));++year;}
    constexpr int months[]={31,28,31,30,31,30,31,31,30,31,30,31};
    int month=1;while(days>=months[month-1]+int(month==2&&leap(year))){days-=months[month-1]+int(month==2&&leap(year));++month;}
    out={year,month,static_cast<int>(days)+1,static_cast<int>(rem/3600000000LL),static_cast<int>(rem/60000000LL%60),static_cast<int>(rem/1000000%60),static_cast<int>(rem%1000000)};
    return true;
}
}
extern "C" time_t time(time_t *out) noexcept {
    int64_t us;if(!umi::calendar_now(us))return static_cast<time_t>(-1);
    static_assert(sizeof(time_t)==8,"64-bit time ABI required");
    time_t seconds=us/1000000-(us%1000000<0);
    if(out)*out=seconds;
    return seconds;
}
