#pragma once
#include "activity.h"
namespace umi {
// Provision once, before interpreter startup, for a single generation.
// UTC microseconds since Unix epoch, paired with the local monotonic clock.
struct CalendarAnchor { uint64_t generation; int64_t utc_us; uint64_t monotonic_us; };
struct CalendarDate { int year,month,day,hour,minute,second,microsecond; };
bool bind_calendar(Activities &,const CalendarAnchor &);
bool calendar_now(int64_t &);
bool calendar_decode(int64_t,CalendarDate &);
// Caller must quiesce and retire the entire generation before unbinding.
bool unbind_calendar(Activities &,uint64_t generation);
}
