#include "RexxCore.h"
#include "RexxDateTime.hpp"
#include "SystemInterpreter.hpp"
#include "NativeCalendar.hpp"
void SystemInterpreter::getCurrentTime(RexxDateTime *date){
    int64_t us;umi::CalendarDate v;
    // Upstream unconditionally marks the timestamp valid after this void call.
    // A missing/broken time source is a generation fault, not a fake date.
    if(!date||!umi::calendar_now(us)||!umi::calendar_decode(us,v))__builtin_trap();
    date->year=v.year;date->month=v.month;date->day=v.day;
    date->hours=v.hour;date->minutes=v.minute;date->seconds=v.second;
    date->microseconds=v.microsecond;date->timeZoneOffset=0;date->valid=true;
}
